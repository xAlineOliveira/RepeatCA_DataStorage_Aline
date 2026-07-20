// NYC Yellow Taxi analytical queries for MongoDB.
const dbName = "nyc_taxi";
const taxiDb = db.getSiblingDB(dbName);

print("QUERY 1 - WHERE equivalent: expensive card-paid journeys");
printjson(taxiDb.trips.find(
  { payment_type: 1, total_amount: { $gte: 75 } },
  { _id: 0, pickup_datetime: 1, pu_location_id: 1, trip_distance: 1, total_amount: 1 }
).sort({ total_amount: -1 }).limit(10).toArray());

print("QUERY 2 - GROUP BY and ORDER BY equivalent: busiest pickup zones");
printjson(taxiDb.trips.aggregate([
  { $group: {
      _id: "$pu_location_id",
      trip_count: { $sum: 1 },
      average_distance: { $avg: "$trip_distance" },
      average_revenue: { $avg: "$total_amount" },
      total_revenue: { $sum: "$total_amount" }
  }},
  { $sort: { trip_count: -1 } },
  { $limit: 10 }
]).toArray());

print("QUERY 3 - GROUP BY and ORDER BY equivalent: demand by pickup hour");
printjson(taxiDb.trips.aggregate([
  { $group: {
      _id: { $substrBytes: ["$pickup_datetime", 11, 2] },
      trip_count: { $sum: 1 },
      average_fare: { $avg: "$fare_amount" },
      total_revenue: { $sum: "$total_amount" }
  }},
  { $sort: { trip_count: -1 } }
]).toArray());

print("QUERY 4 - GROUP BY and ORDER BY equivalent: payment behaviour");
printjson(taxiDb.trips.aggregate([
  { $group: {
      _id: "$payment_type",
      trip_count: { $sum: 1 },
      average_tip: { $avg: "$tip_amount" },
      total_tips: { $sum: "$tip_amount" }
  }},
  { $sort: { trip_count: -1 } }
]).toArray());

print("QUERY 5 - Indexed WHERE and ORDER BY equivalent");
printjson(taxiDb.trips.find(
  { pu_location_id: 132, trip_distance: { $gte: 10 } },
  { _id: 0, pickup_datetime: 1, do_location_id: 1, trip_distance: 1, total_amount: 1 }
).sort({ trip_distance: -1 }).limit(10).toArray());
