package ie.cct.datastorage;

import java.io.IOException;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Reducer;

/** Performs local aggregation to reduce mapper-to-reducer network traffic. */
public final class StatsCombiner
        extends Reducer<Text, StatsWritable, Text, StatsWritable> {
    @Override
    protected void reduce(Text key, Iterable<StatsWritable> values, Context context)
            throws IOException, InterruptedException {
        StatsWritable aggregate = new StatsWritable();
        for (StatsWritable value : values) {
            aggregate.add(value);
        }
        context.write(key, aggregate);
    }
}
