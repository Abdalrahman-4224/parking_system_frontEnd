import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/services/api_service.dart';
import '../data/models/api_models.dart';
import 'ticket_screen.dart';

class HistoryScreen extends StatelessWidget {
  HistoryScreen({super.key});

  final ApiService _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: FutureBuilder<List<Booking>>(
        future: _apiService.getUserBookings(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('فشل تحميل السجل', style: GoogleFonts.cairo()),
                  ElevatedButton(
                    onPressed: () => (context as Element).markNeedsBuild(),
                    child: Text('إعادة المحاولة', style: GoogleFonts.cairo()),
                  ),
                ],
              ),
            );
          }

          final bookings = snapshot.data ?? [];
          final now = DateTime.now();
          final activeBookings = bookings.where((b) {
            try {
              return DateTime.parse(b.endTime).isAfter(now);
            } catch (_) {
              return false;
            }
          }).toList();

          final pastBookings = bookings.where((b) {
            try {
              return DateTime.parse(b.endTime).isBefore(now);
            } catch (_) {
              return true;
            }
          }).toList();

          return SingleChildScrollView(
            child: Column(
              children: [
                _buildHeader(bookings.length),

                // Summary Cards
                Padding(
                  padding: const EdgeInsets.only(top: 20, left: 20, right: 20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSummaryItem(
                            icon: Icons.access_time_filled,
                            iconColor: const Color(0xFF2979FF),
                            bgInfoColor: const Color(0xFFE3F2FD),
                            title: 'إجمالي الحجوزات',
                            value: '${bookings.length}',
                            valueColor: const Color(0xFF2979FF),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildSummaryItem(
                            icon: Icons.payment,
                            iconColor: const Color(0xFFD500F9),
                            bgInfoColor: const Color(0xFFF3E5F5),
                            title: 'نشط الآن',
                            value: '${activeBookings.length}',
                            valueColor: const Color(0xFFD500F9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Active Bookings Section
                if (activeBookings.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'الحجوزات النشطة',
                        style: GoogleFonts.cairo(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...activeBookings.map(
                    (b) => _buildBookingCard(context, b, true),
                  ),
                  const SizedBox(height: 24),
                ],

                // Past Bookings Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'الحجوزات السابقة',
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                if (pastBookings.isEmpty && activeBookings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.history, size: 60, color: Colors.grey[300]),
                        Text(
                          'لا يوجد سجل بعد',
                          style: GoogleFonts.cairo(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                else
                  ...pastBookings.map(
                    (b) => _buildBookingCard(context, b, false),
                  ),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(int count) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 180,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF8E2DE2), Color(0xFFC00078)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
          ),
          padding: const EdgeInsets.only(top: 40, left: 20, right: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'سجل الحجوزات',
                    style: GoogleFonts.cairo(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.calendar_month_outlined,
                    color: Colors.white,
                    size: 32,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBookingCard(
    BuildContext context,
    Booking booking,
    bool isActive,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                TicketScreen(booking: booking, justBooked: false),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: isActive
              ? Border.all(color: const Color(0xFF00D68F), width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFF00D68F).withValues(alpha: 0.1)
                        : Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isActive ? 'نشط الآن' : 'منتهي',
                    style: GoogleFonts.cairo(
                      color: isActive ? const Color(0xFF00D68F) : Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '${_calculateTotalAmount(booking)} د.ع',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: const Color(0xFF304FFE),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.location_on,
                    color: Color(0xFF304FFE),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'موقف رقم ${booking.spotNumber}',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      _formatDate(booking.startTime),
                      style: GoogleFonts.cairo(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      // Simple manual format or use intl if imported
      return "${date.year}-${date.month}-${date.day} ${date.hour}:${date.minute}";
    } catch (_) {
      return isoString;
    }
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required Color iconColor,
    required Color bgInfoColor,
    required String title,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: bgInfoColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  String _calculateTotalAmount(Booking booking) {
    try {
      final start = DateTime.parse(booking.startTime);
      final end = DateTime.parse(booking.endTime);
      final duration = end.difference(start);
      final hours = (duration.inMinutes / 60).ceil();
      final effectiveHours = hours > 0 ? hours : 1;
      return '${(effectiveHours * 1000).toInt()}';
    } catch (e) {
      return booking.totalAmount;
    }
  }
}
