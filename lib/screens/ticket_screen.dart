import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'home_screen.dart';
import '../data/models/api_models.dart';
import '../data/services/api_service.dart';
import '../utils/notification_service.dart';

class TicketScreen extends StatefulWidget {
  final Booking booking;
  final String locationId; // To fetch location name if needed
  final bool justBooked;

  const TicketScreen({
    super.key,
    required this.booking,
    this.locationId = '',
    this.justBooked = false,
  });

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  late Timer _timer;
  Duration _remainingTime = Duration.zero;
  final ApiService _apiService = ApiService();
  bool _isExtending = false;

  @override
  void initState() {
    super.initState();
    _calculateRemainingTime();
    _startTimer();
  }

  void _calculateRemainingTime() {
    final endTime = DateTime.parse(widget.booking.endTime);
    final now = DateTime.now();
    if (endTime.isAfter(now)) {
      setState(() {
        _remainingTime = endTime.difference(now);
      });
    } else {
      setState(() {
        _remainingTime = Duration.zero;
      });
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 0) {
        setState(() {
          _remainingTime = _remainingTime - const Duration(seconds: 1);
        });
      } else {
        _timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  Future<void> _showExtendModal() async {
    int hoursToAdd = 1;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          int totalAmount = hoursToAdd * 1000; // Mock rate

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'تمديد الوقت',
                  style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: hoursToAdd > 1
                          ? () => setModalState(() => hoursToAdd--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                      iconSize: 32,
                      color: hoursToAdd > 1 ? Colors.black : Colors.grey,
                    ),
                    const SizedBox(width: 24),
                    Text(
                      '$hoursToAdd ساعات',
                      style: GoogleFonts.cairo(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 24),
                    IconButton(
                      onPressed: () => setModalState(() => hoursToAdd++),
                      icon: const Icon(Icons.add_circle_outline),
                      iconSize: 32,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'المبلغ الإجمالي',
                      style: GoogleFonts.cairo(color: Colors.grey),
                    ),
                    Text(
                      '$totalAmount د.ع',
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF304FFE),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isExtending
                        ? null
                        : () async {
                            // Simulate Payment & Extend
                            Navigator.pop(ctx); // Close sheet
                            _processExtension(hoursToAdd);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF304FFE),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      'دفع وتمديد',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _processExtension(int hours) async {
    setState(() => _isExtending = true);
    try {
      await _apiService.extendBooking(widget.booking.id, hours, 'balance');

      // Update timer locally for immediate feedback
      setState(() {
        _remainingTime += Duration(hours: hours);
        _isExtending = false;
      });

      // Update Notification
      // We need a refreshed booking object with new endTime.
      // Since ApiService doesn't return the updated booking, we construct a temp one or refetch.
      // For now, let's just calculate new endTime based on hours added.
      // Ideally, API should return updated booking.
      // We'll trust the successful call and update local notification.
      final currentEndTime = DateTime.parse(widget.booking.endTime);
      final newEndTime = currentEndTime.add(Duration(hours: hours));

      // Create a temporary booking object with updated time for notification service
      final updatedBooking = Booking(
        id: widget.booking.id,
        spotNumber: widget.booking.spotNumber,
        startTime: widget.booking.startTime,
        endTime: newEndTime.toIso8601String(),
        totalAmount: widget.booking.totalAmount, // Not used for notification
        status: widget.booking.status,
        vehicleNumber: widget.booking.vehicleNumber,
      );

      await NotificationService().scheduleBookingNotifications(updatedBooking);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم تمديد الوقت بنجاح!', style: GoogleFonts.cairo()),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isExtending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'فشل التمديد: ${e.toString()}',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.justBooked) {
      // Simple confetti or success could go here if we had packages
    }

    // Determine circular progress
    // Assume 4 hours max for visual circle or calculate based on total duration?
    // Simplified: visual circle

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: Text(
          'تذكرتي',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () {
            // If from booking flow, go to Home
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const HomeScreen()),
              (route) => false,
            );
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Timer Card with Gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667EEA).withValues(alpha: 0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    'الوقت المتبقي',
                    style: GoogleFonts.cairo(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _formatDuration(_remainingTime),
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'الموقف رقم ${widget.booking.spotNumber}',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Info Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    'وقت الدخول',
                    _formatTime(widget.booking.startTime),
                  ),
                  const Divider(height: 32),
                  _buildDetailRow(
                    'وقت الخروج',
                    _formatTime(widget.booking.endTime),
                  ),
                  const Divider(height: 32),
                  _buildDetailRow(
                    'رقم اللوحة',
                    widget.booking.vehicleNumber ?? 'غير محدد',
                    icon: Icons.directions_car,
                  ),
                  const Divider(height: 32),
                  _buildDetailRow(
                    'المبلغ المدفوع',
                    '${_calculateTotalAmount()} د.ع',
                  ),
                  const Divider(height: 32),
                  _buildDetailRow(
                    'الحالة',
                    DateTime.now().isBefore(
                              DateTime.parse(widget.booking.endTime),
                            ) &&
                            (widget.booking.status == 'active' ||
                                widget.booking.status == 'confirmed')
                        ? 'نشط'
                        : 'منتهي',
                    isStatus: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Extend Button
            if (_remainingTime.inSeconds > 0)
              SizedBox(
                width: double.infinity,
                height: 58,
                child: OutlinedButton.icon(
                  onPressed: _isExtending ? null : _showExtendModal,
                  icon: const Icon(Icons.more_time),
                  label: Text(
                    'تمديد الوقت',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF304FFE),
                    side: const BorderSide(color: Color(0xFF304FFE), width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      return DateFormat('hh:mm a').format(date);
    } catch (e) {
      return isoString;
    }
  }

  String _calculateTotalAmount() {
    try {
      final start = DateTime.parse(widget.booking.startTime);
      final end = DateTime.parse(widget.booking.endTime);
      final duration = end.difference(start);
      // Ceiling hours to ensuring partial hours count as full
      final hours = (duration.inMinutes / 60).ceil();
      // Ensure at least 1 hour if duration is very short but booked
      final effectiveHours = hours > 0 ? hours : 1;
      return '${(effectiveHours * 1000).toInt()}';
    } catch (e) {
      return widget.booking.totalAmount; // Fallback
    }
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isStatus = false,
    IconData? icon,
  }) {
    Color valueColor = Colors.black87;
    if (isStatus) {
      valueColor = value == 'نشط' ? Colors.green : Colors.red;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: Colors.grey[600]),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: GoogleFonts.cairo(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
        Text(
          value,
          style: GoogleFonts.cairo(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}
