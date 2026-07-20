package ie.cct.datastorage;

import java.time.Duration;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/** Parses the normalized CSV produced by prepare_taxi_data.py. */
public final class TaxiRecord {
    private static final DateTimeFormatter DATE_TIME =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    public final LocalDateTime pickup;
    public final LocalDateTime dropoff;
    public final double distance;
    public final String pickupZone;
    public final String paymentType;
    public final double fare;
    public final double tip;
    public final double total;

    private TaxiRecord(String[] fields) {
        pickup = LocalDateTime.parse(fields[1], DATE_TIME);
        dropoff = LocalDateTime.parse(fields[2], DATE_TIME);
        distance = parseDouble(fields[4]);
        pickupZone = fields[5];
        paymentType = fields[7];
        fare = parseDouble(fields[8]);
        tip = parseDouble(fields[9]);
        total = parseDouble(fields[10]);
    }

    public static TaxiRecord parse(String line) {
        if (line.startsWith("vendor_id,")) {
            return null;
        }
        String[] fields = line.split(",", -1);
        if (fields.length < 14 || fields[1].isBlank() || fields[2].isBlank()) {
            throw new IllegalArgumentException("Incomplete taxi record");
        }
        return new TaxiRecord(fields);
    }

    public double durationMinutes() {
        long seconds = Duration.between(pickup, dropoff).getSeconds();
        return seconds >= 0 && seconds <= 86_400 ? seconds / 60.0 : 0.0;
    }

    public boolean isAnalyticallyValid() {
        return distance >= 0 && distance < 500 && fare >= 0 && total >= 0;
    }

    private static double parseDouble(String value) {
        return value == null || value.isBlank() ? 0.0 : Double.parseDouble(value);
    }
}
