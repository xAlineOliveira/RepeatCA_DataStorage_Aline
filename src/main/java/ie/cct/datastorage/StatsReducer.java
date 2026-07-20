package ie.cct.datastorage;

import java.io.IOException;
import java.util.Locale;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Reducer;

/** Emits count, totals, and averages for each analytical grouping key. */
public final class StatsReducer extends Reducer<Text, StatsWritable, Text, Text> {
    @Override
    protected void reduce(Text key, Iterable<StatsWritable> values, Context context)
            throws IOException, InterruptedException {
        StatsWritable aggregate = new StatsWritable();
        for (StatsWritable value : values) {
            aggregate.add(value);
        }
        double count = aggregate.getCount();
        String result = String.format(Locale.ROOT,
                "%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f",
                aggregate.getCount(),
                aggregate.getDistance(),
                aggregate.getFare(),
                aggregate.getTip(),
                aggregate.getTotal(),
                aggregate.getDistance() / count,
                aggregate.getTotal() / count,
                aggregate.getDurationMinutes() / count);
        context.write(key, new Text(result));
    }
}
