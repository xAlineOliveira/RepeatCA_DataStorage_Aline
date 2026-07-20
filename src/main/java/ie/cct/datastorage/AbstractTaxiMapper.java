package ie.cct.datastorage;

import java.io.IOException;
import org.apache.hadoop.io.LongWritable;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Mapper;

/** Shared validation and counter handling for every taxi analysis mapper. */
public abstract class AbstractTaxiMapper
        extends Mapper<LongWritable, Text, Text, StatsWritable> {

    public enum DataQuality { VALID_RECORDS, INVALID_RECORDS, HEADER_ROWS }

    protected abstract String groupKey(TaxiRecord record);

    @Override
    protected void map(LongWritable offset, Text value, Context context)
            throws IOException, InterruptedException {
        String line = value.toString();
        if (line.startsWith("vendor_id,")) {
            context.getCounter(DataQuality.HEADER_ROWS).increment(1);
            return;
        }
        try {
            TaxiRecord record = TaxiRecord.parse(line);
            if (record == null || !record.isAnalyticallyValid()) {
                context.getCounter(DataQuality.INVALID_RECORDS).increment(1);
                return;
            }
            context.write(new Text(groupKey(record)), new StatsWritable(
                    1, record.distance, record.fare, record.tip,
                    record.total, record.durationMinutes()));
            context.getCounter(DataQuality.VALID_RECORDS).increment(1);
        } catch (RuntimeException ex) {
            context.getCounter(DataQuality.INVALID_RECORDS).increment(1);
        }
    }
}
