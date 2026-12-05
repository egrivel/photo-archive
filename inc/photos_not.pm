# Module: Photo Notifications (pnot)
#
# Supporting the notification system. General principle: any event resulting in
# a notification writes a row in the notification table. The notification
# receives a unique ID (basically, row number). Clients can ask for new
# notifications since the last one they received.
#
# Notifications have:
#  notId      : unique ID (row number)
#  type       : type of notification; types must be known by both producers and
#               consumers
#  description: short text describing the notification
#  data       : additional data (type-specific) for the notification (JSON)
#  timestamp  : when the notification was created

use photos_common;
use photos_sql;

sub pnot_add_table {
  my $query = "CREATE TABLE IF NOT EXISTS notifications ("
   . "notId       INT NOT NULL AUTO_INCREMENT PRIMARY KEY, "
   . "type        CHAR(31), "
   . "description TEXT, "
   . "timestamp   TIMESTAMP "  # automatically set to now() on insert and update
   . ")";

  print "$query\n";
  psql_command($query);
  print "done\n";
}

return 1;
