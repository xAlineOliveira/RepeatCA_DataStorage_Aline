package ie.cct.datastorage;

import org.apache.hadoop.conf.Configuration;
import org.apache.hadoop.fs.FileSystem;
import org.apache.hadoop.fs.Path;
import org.apache.hadoop.io.Text;
import org.apache.hadoop.mapreduce.Job;
import org.apache.hadoop.mapreduce.lib.input.FileInputFormat;
import org.apache.hadoop.mapreduce.lib.output.FileOutputFormat;

/** Runs three independent MapReduce analyses against the same HDFS input. */
public final class TaxiAnalysisDriver {
    public static final class HourMapper extends AbstractTaxiMapper {
        @Override protected String groupKey(TaxiRecord r) {
            return String.format("%02d:00", r.pickup.getHour());
        }
    }

    public static final class ZoneMapper extends AbstractTaxiMapper {
        @Override protected String groupKey(TaxiRecord r) { return r.pickupZone; }
    }

    public static final class PaymentMapper extends AbstractTaxiMapper {
        @Override protected String groupKey(TaxiRecord r) { return r.paymentType; }
    }

    private static boolean runJob(Configuration conf, String name,
                                  Class<? extends AbstractTaxiMapper> mapper,
                                  Path input, Path output) throws Exception {
        FileSystem fs = output.getFileSystem(conf);
        if (fs.exists(output)) {
            fs.delete(output, true);
        }
        Job job = Job.getInstance(conf, name);
        job.setJarByClass(TaxiAnalysisDriver.class);
        job.setMapperClass(mapper);
        job.setCombinerClass(StatsCombiner.class);
        job.setReducerClass(StatsReducer.class);
        job.setMapOutputKeyClass(Text.class);
        job.setMapOutputValueClass(StatsWritable.class);
        job.setOutputKeyClass(Text.class);
        job.setOutputValueClass(Text.class);
        FileInputFormat.addInputPath(job, input);
        FileOutputFormat.setOutputPath(job, output);
        return job.waitForCompletion(true);
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 2) {
            System.err.println("Usage: TaxiAnalysisDriver <input> <output-base>");
            System.exit(2);
        }
        Configuration conf = new Configuration();
        Path input = new Path(args[0]);
        Path base = new Path(args[1]);
        boolean success = runJob(conf, "Taxi demand by pickup hour",
                HourMapper.class, input, new Path(base, "hourly"));
        success &= runJob(conf, "Taxi performance by pickup zone",
                ZoneMapper.class, input, new Path(base, "pickup-zone"));
        success &= runJob(conf, "Taxi behaviour by payment type",
                PaymentMapper.class, input, new Path(base, "payment"));
        System.exit(success ? 0 : 1);
    }
}
