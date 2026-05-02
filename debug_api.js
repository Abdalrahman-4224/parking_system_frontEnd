const https = require('http');

const url = 'https://nahdataliraq.org/api/v1/locations';

console.log(`Fetching from ${url}...`);

https.get(url, (res) => {
    let data = '';

    res.on('data', (chunk) => {
        data += chunk;
    });

    res.on('end', () => {
        try {
            const json = JSON.parse(data);
            console.log('Response Status:', res.statusCode);

            if (json.success && json.data && json.data.length > 0) {
                console.log('Found', json.data.length, 'locations.');
                const first = json.data[0];
                console.log('First Location Name:', first.name);
                console.log('ID:', first.id);
                console.log('Keys in object:', Object.keys(first));

                if (first.geoJson) {
                    console.log('✅ geoJson is PRESENT.');
                    console.log('Type:', typeof first.geoJson);
                    if (typeof first.geoJson === 'object') {
                        console.log('Is Array?', Array.isArray(first.geoJson));
                        // console.log('Preview:', JSON.stringify(first.geoJson).substring(0, 100));
                    } else {
                        console.log('Preview:', String(first.geoJson).substring(0, 100));
                    }
                } else {
                    console.log('❌ geoJson is NULL or UNDEFINED.');
                    // Check for case sensitivity issues
                    const lowerKeys = Object.keys(first).map(k => k.toLowerCase());
                    if (lowerKeys.includes('geojson')) {
                        console.log('⚠️  But found a key similar to geojson!');
                    }
                }

                // Check specifically for "مواقف شارع الربيعي" if possible
                const rubei = json.data.find(l => l.name.includes('الربيعي'));
                if (rubei) {
                    console.log('\n--- Checking Al Rubei Specifics ---');
                    console.log('Name:', rubei.name);
                    console.log('Has GeoJSON?', !!rubei.geoJson);
                }

            } else {
                console.log('No data found or success=false');
                console.log(data.substring(0, 200));
            }
        } catch (e) {
            console.error('Error parsing JSON:', e.message);
            console.log('Raw Data:', data.substring(0, 200));
        }
    });

}).on('error', (err) => {
    console.error('Error fetching data:', err.message);
});
