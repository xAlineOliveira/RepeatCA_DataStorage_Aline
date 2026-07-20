package ie.cct.datastorage;

import java.io.DataInput;
import java.io.DataOutput;
import java.io.IOException;
import org.apache.hadoop.io.Writable;

/** Compact intermediate value transferred from mappers to reducers. */
public final class StatsWritable implements Writable {
    private long count;
    private double distance;
    private double fare;
    private double tip;
    private double total;
    private double durationMinutes;

    public StatsWritable() {}

    public StatsWritable(long count, double distance, double fare, double tip,
                         double total, double durationMinutes) {
        set(count, distance, fare, tip, total, durationMinutes);
    }

    public void set(long count, double distance, double fare, double tip,
                    double total, double durationMinutes) {
        this.count = count;
        this.distance = distance;
        this.fare = fare;
        this.tip = tip;
        this.total = total;
        this.durationMinutes = durationMinutes;
    }

    public void add(StatsWritable other) {
        count += other.count;
        distance += other.distance;
        fare += other.fare;
        tip += other.tip;
        total += other.total;
        durationMinutes += other.durationMinutes;
    }

    public long getCount() { return count; }
    public double getDistance() { return distance; }
    public double getFare() { return fare; }
    public double getTip() { return tip; }
    public double getTotal() { return total; }
    public double getDurationMinutes() { return durationMinutes; }

    @Override
    public void write(DataOutput out) throws IOException {
        out.writeLong(count);
        out.writeDouble(distance);
        out.writeDouble(fare);
        out.writeDouble(tip);
        out.writeDouble(total);
        out.writeDouble(durationMinutes);
    }

    @Override
    public void readFields(DataInput in) throws IOException {
        count = in.readLong();
        distance = in.readDouble();
        fare = in.readDouble();
        tip = in.readDouble();
        total = in.readDouble();
        durationMinutes = in.readDouble();
    }
}
