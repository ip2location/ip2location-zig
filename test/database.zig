const std = @import("std");
const ip2location = @import("ip2location");

const db1_ipv4_path = "test/testdata/ip2location-db1-sample.ipv4.bin";
const db1_ipv6_path = "test/testdata/ip2location-db1-sample.ipv6.bin";

fn expectCode(db: *const ip2location.Database, ip: []const u8, code: []const u8) !void {
    const record = try db.lookup(ip);
    try std.testing.expect(record.country_code != null);
    try std.testing.expectEqualStrings(code, record.country_code.?);
}

test "IPv4 country lookup" {
    var threaded: std.Io.Threaded = .init(std.testing.allocator, .{});
    defer threaded.deinit();
    var db = try ip2location.Database.open(threaded.io(), db1_ipv4_path);
    defer db.deinit();

    try expectCode(&db, "2.21.108.1", "DE");
    try expectCode(&db, "2.56.72.154", "US");
    try expectCode(&db, "2.23.134.231", "US");
}

test "IPv6 lookup and IPv4 forms" {
    var threaded: std.Io.Threaded = .init(std.testing.allocator, .{});
    defer threaded.deinit();
    var db = try ip2location.Database.open(threaded.io(), db1_ipv6_path);
    defer db.deinit();

    try expectCode(&db, "2.21.108.1", "DE");
    try expectCode(&db, "2a04:4e41:180:3001::1", "VE");
    try expectCode(&db, "::ffff:2.21.108.1", "DE");
    try expectCode(&db, "2002:0215:6c01::1", "DE");
}

test "metadata and field support" {
    var threaded: std.Io.Threaded = .init(std.testing.allocator, .{});
    defer threaded.deinit();
    var db = try ip2location.Database.open(threaded.io(), db1_ipv4_path);
    defer db.deinit();

    const meta = db.metadata();
    try std.testing.expectEqual(@as(u8, 1), meta.db_type);
    try std.testing.expect(db.supportsIpv4());
    try std.testing.expect(!db.supportsIpv6());

    const record = try db.lookup("2.21.108.1");
    try std.testing.expectEqualStrings("Germany", record.country_name.?);
    try std.testing.expect(record.region == null);
    try std.testing.expect(record.city == null);
    try std.testing.expect(record.latitude == null);
    try std.testing.expect(record.asn == null);
}

test "runtime field access" {
    var threaded: std.Io.Threaded = .init(std.testing.allocator, .{});
    defer threaded.deinit();
    var db = try ip2location.Database.open(threaded.io(), db1_ipv4_path);
    defer db.deinit();

    const record = try db.lookup("2.21.108.1");
    try std.testing.expectEqualStrings("DE", record.get(.country_code).?.string);
    try std.testing.expectEqualStrings("Germany", record.get(.country_name).?.string);
    try std.testing.expect(record.get(.city) == null);
}

test "invalid input" {
    var threaded: std.Io.Threaded = .init(std.testing.allocator, .{});
    defer threaded.deinit();
    var db = try ip2location.Database.open(threaded.io(), db1_ipv4_path);
    defer db.deinit();

    try std.testing.expectError(ip2location.Error.InvalidAddress, db.lookup("not an ip"));
    try std.testing.expectError(ip2location.Error.Ipv6NotInDatabase, db.lookup("2001:4860:4860::8888"));
}
