# Module: pdb - Photos Database
# This module handles interactions with the "images", "sets", and "tags"
# tables.
# Also handles the following, introduced with database version 1.6
#  - potd
#    - imageId
#    - date
#    - nr
#    - description
#  - favorites
#    - userId
#    - imageId
#    - favoriteType (allow for different types of favorite)
#    - category (allow people to use their own categories for labeling)
#    - notes
use photos_common;
use photos_sql;

my @image_fields = (
  "imageid",
  "sortid",
  "setid",    # used to get images of a set
  "title",
  "datetime",
  "year",
  "description",
  "comment",
  "orientation",
  "location",
  "category",
  "quality",
  "rotation",
  "copyright",
  "latlong",
  "persons",
  "type",
);

# List of image fields starting with database version 1.4
my @image_fields4 = (
  "imageid",
  "sortid",
  "setid",    # used to get images of a set
  "title",
  "datetime",
  "year",
  "description",
  "comment",
  "orientation",
  "location",
  "category",
  "origWidth",
  "origHeight",
  "editedWidth",
  "editedHeight",
  "addedDateTime",
  "quality",
  "rotation",
  "copyright",
  "latlong",
  "persons",
  "type",
);

# List of image fields starting with database version 1.5
my @image_fields5 = (
  "imageid",     # ID for the image
  "sortid",      # sort ID for the image
  "setid",       # set to which the image belongs
  "title",       # image title
  "datetime",    # timestamp for the image, can be fuzzy
  "year",        # year for the image
  "description", # image description
  "comment",     # comment, not really used
  "orientation", # orientation (landscape/portrait/etc)
  "location",    # location (text), not really used
  "category",    # category, "r" for regular, etc.
  "origWidth",   # width of the original image
  "origHeight",  # height of the original image
  "editedWidth", # width of the edited image
  "editedHeight", # height of the edited image
  # Note: the addedDateTime field is driven by the status of the photo. The
  # photo is considered "added" to the archive when its status changes
  # from NEW to something else. If a photo's status changes from AVAIL to
  # NEW and then back to AVAIL, the addedDateTime will be updated.
  "addedDateTime", # timestamp when the photo was added to the database, in
                   # YYYY-MM-DD hh:mm:ss format
  "quality",     # quality, number from 0 to 5
  "rotation",    # rotation, one of 0, 90, 180, or 270 (string)
  "copyright",   # copyright if not the default
  "latlong",     # GPS coordinates in the format degree-minute-second:
                 # <nr> deg <nr>' <nr>" N, <nr> deg <nr>' <nr>" W
                 # Minute and second marks are encoded &apos; and &quot;
  "persons",     # Original text entry for the people in the image
                 # (semicolon separated), used to generate the persons
                 # connection table entries.
  "type",        # "MOV" for movies, otherwise blank
  "status",      # Status, one of NEW, AVAIL, or RESTR
);

# List of image fields starting with database version 1.5
my @image_fields6 = (
  "imageid",     # ID for the image
  "sortid",      # sort ID for the image
  "setid",       # set to which the image belongs
  "title",       # image title
  "datetime",    # timestamp for the image, can be fuzzy
  "year",        # year for the image
  "description", # image description
  "comment",     # comment, not really used
  "orientation", # orientation (landscape/portrait/etc)
  "location",    # location (text), not really used
  "category",    # category, "r" for regular, etc.
  "origWidth",   # width of the original image
  "origHeight",  # height of the original image
  "editedWidth", # width of the edited image
  "editedHeight", # height of the edited image
  # Note: the addedDateTime field is driven by the status of the photo. The
  # photo is considered "added" to the archive when its status changes
  # from NEW to something else. If a photo's status changes from AVAIL to
  # NEW and then back to AVAIL, the addedDateTime will be updated.
  "addedDateTime", # timestamp when the photo was added to the database, in
                   # YYYY-MM-DD hh:mm:ss format
  "quality",     # quality, number from 0 to 5
  "rotation",    # rotation, one of 0, 90, 180, or 270 (string)
  "copyright",   # copyright if not the default
  "latlong",     # GPS coordinates in the format degree-minute-second:
                 # <nr> deg <nr>' <nr>" N, <nr> deg <nr>' <nr>" W
                 # Minute and second marks are encoded &apos; and &quot;
  "persons",     # Original text entry for the people in the image
                 # (semicolon separated), used to generate the persons
                 # connection table entries.
  "type",        # "MOV" for movies, otherwise blank
  "status",      # Status, one of NEW, AVAIL, or RESTR
  "potdNr",      # PotD number
  "potdDate",    # PotD date
  "potdDescription", # PotD description
);

my @set_fields = (
  "setid", "sortid", "datetime", "title",
  "description", "comment", "category", "year",
  "copyright",
);

my @set_fields5 = (
  "setid",       # ID for the set
  "sortid",      # sort ID for the set
  "datetime",    # timestamp for the set, text, can be fuzzy
  "title",       # title for the set
  "description", # description for the set
  "comment",     # comment, not really used
  "category",    # category, "r" is regular, etc.
  "year",        # year for the set
  "copyright",   # copyright, if different than default
  "status",      # status, one of NEW, AVAIL, RESTR
  "groupId",     # group to which the set belongs
);

# Tags was used for AI tags, no longer actively updated
my @tag_fields = (
  "imageid",
  "source",
  "tag",
  "confidence"
);

my @group_fields = (
  "groupId",     # ID for the group
  "type",        # group type, Year or Other
  "description", # description for the group
);

my @potd_fields = (
  "imageId",     # image used in photo of the day
  "potdNr",      # photo of the day number
  "date",        # day on which this was photo of the day
  "description", # description used for photo of the day
);

my @favorites_fields = (
  "userId",      # user who marked this as favorite
  "imageId",     # image marked as favorite
  "type",        # favorite type, default = "heart", no other values yet
  "category",    # user-specified category, default null
  "dateTime",    # timestamp when favorite was added
  "notes",       # user's notes / comments, default null
);

my $cur_image = "";
my $cur_set = "";
my %image_data = ();
my %set_data = ();

my $cur_save_image = "";
my $cur_save_set = "";
my %save_image_data = ();
my %save_set_data = ();
my $cur_image_changed = 0;
my $cur_set_changed = 0;

sub pdb_init {
  return psql_init();
}

sub pdb_is_numeric_field {
  my $field_name = $_[0];

  if (($field_name =~ /Width$/)
      || ($field_name =~ /Height$/)
      || ($field_name eq "potdNr")) {
    return 1;
  }

  return 0;
}

sub pdb_is_date_time_field {
  my $field_name = $_[0];

  if ($field_name eq "addedDateTime") {
    return 1;
  }

  return 0;
}

sub pdb_add_tag_table {
  # hard-code the query, since the primary key has to include both the image
  # ID and the tag (otherwise it's not unique).
  my $query =
      "CREATE TABLE tags ("
    . "imageid    CHAR(31), "
    . "source     TEXT, "
    . "tag        TEXT, "
    . "confidence FLOAT(10, 7), "
    . "updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, "
    . "PRIMARY KEY(imageid, tag(31))" . ")";
  psql_command($query);

  return "OK";
}

sub pdb_add_group_table {
  my $query =
      "CREATE TABLE groups ("
    . "groupId     CHAR(16), "
    . "type        CHAR(16), "
    . "description TEXT, "
    . "updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, "
    . "PRIMARY KEY(groupId) "
    . ")";
  psql_command($query);

  return "OK";
}

sub pdb_add_potd_table {
  my $query =
      "CREATE TABLE IF NOT EXISTS potd ("
    . "imageId     CHAR(16), "
    . "potdNr      INT, "
    . "date        CHAR(10), " #
    . "description TEXT, "
    . "PRIMARY KEY(imageId), "
    . "KEY(date) "
    . ")";
  psql_command($query);

  return "OK";
}

sub pdb_add_favorites_table {
  my $query =
      "CREATE TABLE IF NOT EXISTS favorites ("
    . "userId      CHAR(16), "
    . "imageId     CHAR(16), "
    . "type        CHAR(16), "
    . "category    CHAR(31), "
    . "dateTime    CHAR(20), " # YYYY-MM-DD hh:mm:ss
    . "notes       TEXT, "
    . "PRIMARY KEY(imageId, userId), "
    . "KEY(userId, imageId)"
    . ")";

  print "$query\n";
  psql_command($query);
  print "done\n";

  return "OK";
}

sub pdb_create_tables {
  return "no init" if (!pdb_init());

  # create the images table with the original fields, add the newer fields
  # later
  psql_create_table("images", \@image_fields, 16);
  psql_create_table("sets", \@set_fields, 8);

  my $query =
    "CREATE INDEX setcat ON images (setid(8), category(3), imageid(16));";
  psql_command($query);

  pdb_add_tag_table();
  pdb_add_group_table();
  pdb_add_potd_table();

  # The create table command basically only handles text fields. Starting with
  # version 1.3, we are adding number and date-time fields which are not
  # supported by the psql_create_table function. In the future, we want to
  # have custom SQL to create the table right the first time, but for now,
  # just call the migration function.
  pdb_image_table_to_1_4();
  pdb_image_table_to_1_5();
  pdb_image_table_to_1_6();
  pdb_set_table_to_1_5();

  return "OK";
}

# Upgrade the image table from 1.3 to 1.4, which meant adding the
# following fields:
#  - origWidth
#  - origHeight
#  - editedWidth
#  - editedHeight
#  - addedDateTime
# Also, add an index on the addedDateTime and sortid fields. However,
# to add an index including the sortid, I will first need to convert
# the sortid from a TEXT to a CHAR(31) type... Note: I checked the
# actual photo archive, and the longest sort ID there is 22 characters.
sub pdb_image_table_to_1_4 {
  my $query = "ALTER TABLE images "
    . "ADD COLUMN origWidth INT(1) AFTER category, "
    . "ADD COLUMN origHeight INT(1) AFTER origWidth, "
    . "ADD COLUMN editedWidth INT(1) AFTER origHeight, "
    . "ADD COLUMN editedHeight INT(1) AFTER editedWidth, "
    . "ADD COLUMN addedDateTime DATETIME AFTER editedHeight";

  psql_command($query);

  $query = "ALTER TABLE images "
    . "MODIFY COLUMN sortid CHAR(31)";

  psql_command($query);

  $query = "CREATE INDEX added ON images(addedDateTime, sortId)";

  psql_command($query);
}

sub pdb_image_table_to_1_5 {
  my $query = "ALTER TABLE images "
    . "ADD COLUMN status CHAR(6) AFTER type ";

  psql_command($query);
}

sub pdb_image_table_to_1_6 {
  my $query = "ALTER TABLE images "
    . "ADD COLUMN potdNr INT(1) after status, "
    . "ADD COLUMN potdDate CHAR(10) after potdNr, "
    . "ADD COLUMN potdDescription TEXT after potdDate";

  print "$query\n";
  psql_command($query);

  $query = "CREATE INDEX potdDate ON images(potdDate, imageId)";

  print "$query\n";
  psql_command($query);
  print "done\n";
}

sub pdb_set_table_to_1_5 {
  my $query = "ALTER TABLE sets "
    . "ADD COLUMN status CHAR(6) AFTER copyright, "
    . "ADD COLUMN groupId CHAR(16) AFTER status ";

  psql_command($query);
}

sub pdb_tables_exist {
  return "no init" if (!pdb_init());

  my $query = "SELECT count(*) FROM information_schema.tables ";
  $query .= "WHERE table_schema='" . setting_get('dbname') . "' ";
  $query .= "AND table_name='images';";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  if (!defined($record)) {
    return 0;
  }
  my $value = psql_get_field(0, 'count(*)', $record);
  return $value;
}

sub pdb_drop_tables {
  return "no init" if (!pdb_init());

  psql_drop_table("images");
  psql_drop_table("sets");
  psql_drop_tagle("tags");

  return "OK";
}

sub pdb_image_exists {
  my $imageid = $_[0];

  return 0 if (!pcom_is_valid($imageid));
  return 0 if (!pdb_init());

  my $image_exists = 1;
  my $query = "SELECT imageid FROM images WHERE imageid='$imageid';";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  if (!defined($record)) {
    # No data retrieved; image does not exist.
    $image_exists = 0;
  }
  return $image_exists;
}

sub pdb_set_exists {
  my $setid = $_[0];

  return 0 if (!pcom_is_set_valid($setid));
  return 0 if (!pdb_init());

  my $set_exists = 1;
  my $query = "SELECT setid FROM sets WHERE setid='$setid';";
  psql_command($query) || return 0;

  my $record = psql_next_record(psql_iterator());
  if (!defined($record)) {
    # No data retrieved; set does not exist.
    $set_exists = 0;
  }
  return $set_exists;
}

# Retrieve the information from an image record and store the retrieved
# information. Return true on success, false on failure.
# Note: if the image does not exist, 'false' is returned.
sub pdb_image_info {
  my $imageid = $_[0];

  return 0 if (!pcom_is_valid($imageid));
  return 1 if ($imageid eq $cur_image);
  return 0 if (!pdb_init());

  my $image_exists = 1;
  my $query = "SELECT * FROM images WHERE imageid='$imageid';";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  my $i;

  %image_data = ();
  if (!defined($record)) {
    # No data retrieved; image does not exist. Set the return
    # value, but still go through the code below to make sure
    # the %image_data hash is properly initialized.
    $image_exists = 0;
  }


  for ($i = 0; defined($image_fields6[$i]); $i++) {
    my $field = $image_fields6[$i];
    my $value = psql_get_field($i, $field, $record);
    $image_data{$field} = $value;
  }
  $cur_image = $imageid;
  return $image_exists;
}

# Retrieve the information from a set record and store the retrieved
# information. Return true on success, false on failure.
sub pdb_set_info {
  my $setid = $_[0];

  return 0 if (!pcom_is_set_valid($setid));
  return 1 if ($setid eq $cur_set);
  return 0 if (!pdb_init());

  my $query = "SELECT * FROM sets WHERE setid='$setid';";

  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  my $i;
  %set_data = ();
  my $set_exists = 1;
  if (!defined($record)) {
    $set_exists = 0;
  } else {
    for ($i = 0; defined($set_fields5[$i]); $i++) {
      my $field = $set_fields5[$i];
      my $value = psql_get_field($i, $field, $record);
      # if ($field eq "groupId") {
      #   print "value for group: '$value'\n";
      # }
      $set_data{$field} = $value;
    }
  }

  $cur_set = $setid;
  return $set_exists;
}

sub pdb_get_sortid {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"sortid"};
}

sub pdb_get_setid {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"setid"};
}

sub pdb_get_title {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"title"};
}

sub pdb_get_datetime {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"datetime"};
}

sub pdb_get_year {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"year"};
}

sub pdb_get_description {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"description"};
}

sub pdb_get_comment {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"comment"};
}

sub pdb_get_orientation {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"orientation"};
}

sub pdb_get_location {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"location"};
}

sub pdb_get_category {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"category"};
}

sub pdb_get_orig_width {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"origWidth"};
}

sub pdb_get_orig_height {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"origHeight"};
}

sub pdb_get_edited_width {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"editedWidth"};
}

sub pdb_get_edited_height {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"editedHeight"};
}

sub pdb_get_added_date_time {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"addedDateTime"};
}

sub pdb_get_quality {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"quality"};
}

sub pdb_get_rotation {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"rotation"};
}

sub pdb_get_copyright {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"copyright"};
}

sub pdb_get_latlong {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"latlong"};
}

sub pdb_get_persons {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"persons"};
}

sub pdb_get_type {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"type"};
}

sub pdb_get_status {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"status"};
}

sub pdb_get_potdNr {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"potdNr"};
}

sub pdb_get_potDate {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"potdDate"};
}

sub pdb_get_potdDescription {
  return "" if (!pdb_image_info($_[0]));
  return $image_data{"potdDescription"};
}

sub pdb_get_setsortid {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"sortid"};
}

sub pdb_get_setdatetime {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"datetime"};
}

sub pdb_get_settitle {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"title"};
}

sub pdb_get_setdescription {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"description"};
}

sub pdb_get_setcomment {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"comment"};
}

sub pdb_get_setcategory {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"category"};
}

sub pdb_get_setyear {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"year"};
}

sub pdb_get_setcopyright {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"copyright"};
}

sub pdb_get_setstatus {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"status"};
}

sub pdb_get_setgroupid {
  return "" if (!pdb_set_info($_[0]));
  return $set_data{"groupId"};
}

sub pdb_image_has_tags {
  my $imageId = $_[0];

  my $query = "SELECT imageid FROM tags WHERE imageid='$imageId' LIMIT 1";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  return defined($record);
}

sub pdb_image_add_tag {
  my $imageId = $_[0];
  my $source = $_[1];
  my $tag = $_[2];
  my $confidence = $_[3];

  # When inserting, ignore existing entries ("insert ignore")
  my $query =
      "INSERT IGNORE INTO tags SET "
    . "imageid='$imageId', "
    . "source='$source', "
    . "tag='$tag', "
    . "confidence=$confidence";
  psql_command($query);
}

sub pdb_image_get_tags {
  my $imageId = $_[0];
  my $result = "";
  my $threshold = setting_get("imagga-threshold");

  # print "Getting tags for $imageId<br/>";
  my $query =
    "SELECT tag, confidence FROM tags WHERE imageid='$imageId' ORDER BY confidence DESC";
  psql_command($query) || return $result;
  my $iterator = psql_iterator();
  while (defined($record = psql_next_record($iterator))) {
    my $tag = psql_get_field(0, "tag", $record);
    my $confidence = psql_get_field(0, "confidence", $record);
    $result .= ", " if ($result ne "");
    $result .= "(" . $tag;
    if ($confidence > $threshold) {
      $result .= " 1)";
    } else {
      $result .= " 2)";
    }

  }

  return $result;
}

sub pdb_tags_get_images {
  my $tags = $_[0];
  my $result = "";

  my $threshold = setting_get("imagga-threshold");

  my $query = "SELECT imageid FROM tags WHERE ";
  my $count = 0;
  while ($tags =~ s/^\s*([^,]+),?\s*//) {
    my $single_tag = $1;
    if ($count) {
      $query .= " OR ";
    }
    $query .= "tag='$single_tag'";
    $count++;
  }

  if ($threshold ne "") {
    $query .= " AND confidence > $threshold";
  }

  psql_command($query) || return $result;

  my $iterator = psql_iterator();
  while (defined($record = psql_next_record($iterator))) {
    my $imageid = psql_get_field(0, "imageid", $record);
    $result .= ", " if ($result ne "");
    $result .= "'$imageid'";
  }

  return $result;
}

sub pdb_set_contains_category {
  my $setid = $_[0];
  my $category = $_[1];

  # Disabled this function; it makes the photos too slow
  # Actually, added an index to the images and now it is fast enough
  return 0 if (!pcom_is_set_valid($setid));
  return 0 if ($category eq "");

  my $query =
    "SELECT imageid FROM images WHERE setid='$setid' AND category='$category' LIMIT 1;";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  return defined($record);
}

sub pdb_open_image {
  my $imageID = $_[0];
  return if (!pcom_is_valid($imageID));

  # Reset existing image data
  %save_image_data = ();

  pdb_image_info($imageID);
  my $i;
  for ($i = 0; defined($image_fields6[$i]); $i++) {
    my $field_name = $image_fields6[$i];
    if (defined($image_data{$field_name})) {
      $save_image_data{$field_name} = $image_data{$field_name};
    } else {
      if (pdb_is_numeric_field($field_name)
        || pdb_is_date_time_field($field_name)) {
        # numeric and date time fields default to undefined
      } else {
        $save_image_data{$field_name} = "";
      }
    }
  }
  $cur_save_image = $imageID;
  $save_image_data{$image_fields6[0]} = $imageID;
  $cur_image_changed = 0;
}

sub pdb_set_sortid {
  if ($save_image_data{"sortid"} ne $_[0]) {
    $save_image_data{"sortid"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_setid {
  if ($save_image_data{"setid"} ne $_[0]) {
    $save_image_data{"setid"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_title {
  if ($save_image_data{"title"} ne $_[0]) {
    $save_image_data{"title"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_datetime {
  if ($save_image_data{"datetime"} ne $_[0]) {
    $save_image_data{"datetime"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_year {
  if ($save_image_data{"year"} ne $_[0]) {
    $save_image_data{"year"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_description {
  if ($save_image_data{"description"} ne $_[0]) {
    $save_image_data{"description"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_comment {
  if ($save_image_data{"comment"} ne $_[0]) {
    $save_image_data{"comment"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_orientation {
  if ($save_image_data{"orientation"} ne $_[0]) {
    $save_image_data{"orientation"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_location {
  if ($save_image_data{"location"} ne $_[0]) {
    $save_image_data{"location"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_category {
  if (defined($_[0])
    && ($_[0] ne "")) {
    if ($save_image_data{"category"} ne $_[0]) {
      $save_image_data{"category"} = $_[0];
      $cur_image_changed = 1;
    }
  }
}

sub pdb_set_orig_width {
  if (defined($_[0])
    && ($_[0] ne "")
    && ($_[0] =~ /^\d*$/)) {
    if (!defined($save_image_data{"origWidth"}) ||($save_image_data{"origWidth"} ne $_[0])) {
      $save_image_data{"origWidth"} = $_[0];
      $cur_image_changed = 1;
    }
  }
}

sub pdb_set_orig_height {
  if (defined($_[0])
    && ($_[0] ne "")
    && ($_[0] =~ /^\d*$/)) {
    if (!defined($save_image_data{"origHeight"}) || ($save_image_data{"origHeight"} ne $_[0])) {
      $save_image_data{"origHeight"} = $_[0];
      $cur_image_changed = 1;
    }
  }
}

sub pdb_set_edited_width {
  if (defined($_[0])
    && ($_[0] ne "")
    && ($_[0] =~ /^\d*$/)) {
    if (!defined($save_image_data{"editedWidth"}) || ($save_image_data{"editedWidth"} ne $_[0])) {
      $save_image_data{"editedWidth"} = $_[0];
      $cur_image_changed = 1;
    }
  }
}

sub pdb_set_edited_height {
  if (defined($_[0])
    && ($_[0] ne "")
    && ($_[0] =~ /^\d*$/)) {
    if (!defined($save_image_data{"editedHeight"}) || ($save_image_data{"editedHeight"} ne $_[0])) {
      $save_image_data{"editedHeight"} = $_[0];
      $cur_image_changed = 1;
    }
  }
}

sub pdb_set_added_date_time {
  if (defined($_[0])
    && ($_[0] ne "")
    && ($_[0] =~ /^\d\d\d\d-\d\d-\d\d \d\d:\d\d:\d\d$/)) {
    if (!defined($save_image_data{"addedDateTime"}) || ($save_image_data{"addedDateTime"} ne $_[0])) {
      $save_image_data{"addedDateTime"} = $_[0];
      $cur_image_changed = 1;
    }
  }
}

sub pdb_set_quality {
  if ($save_image_data{"quality"} ne $_[0]) {
    $save_image_data{"quality"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_rotation {
  if ($save_image_data{"rotation"} ne $_[0]) {
    $save_image_data{"rotation"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_copyright {
  if ($save_image_data{"copyright"} ne $_[0]) {
    $save_image_data{"copyright"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_latlong {
  if ($save_image_data{"latlong"} ne $_[0]) {
    $save_image_data{"latlong"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_persons {
  if ($save_image_data{"persons"} ne $_[0]) {
    $save_image_data{"persons"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_type {
  if ($save_image_data{"type"} ne $_[0]) {
    $save_image_data{"type"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_status {
  if ($save_image_data{"status"} ne $_[0]) {
    $save_image_data{"status"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_potdNr {
  my $nr = $_[0];
  return if ($nr =~ /[^\d]/);
  $nr = int($nr);
  my $oldData = int($save_image_data{"potdNr"});
  if (!$oldData || ($oldData != $nr)) {
    $save_image_data{"potdNr"} = $nr;
    $cur_image_changed = 1;
  }
}

sub pdb_set_potdDate {
  if ($save_image_data{"potdDate"} ne $_[0]) {
    $save_image_data{"potdDate"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_set_potdDescription {
  if ($save_image_data{"potdDescription"} ne $_[0]) {
    $save_image_data{"potdDescription"} = $_[0];
    $cur_image_changed = 1;
  }
}

sub pdb_close_image {
  if (($cur_save_image ne "") && $cur_image_changed) {
    # Check if the image exists
    my $query = "SELECT imageid FROM images WHERE imageid='$cur_save_image';";
    my $end = "";
    psql_command($query);
    my $record = psql_next_record(psql_iterator());
    # If the image exists, update, otherwise insert
    if (defined($record)) {
      $query = "UPDATE images SET ";
      $end = " WHERE imageid = '$cur_save_image'";
      # must be a numeric value
      if (!defined($save_image_data{"potdNr"})
         || $save_image_data{"potdNr"} eq "") {
       $save_image_data{"potdNr"} = 0;
      }
    } else {
      $query = "INSERT INTO images SET ";
    }
    # Loop through the fields setting the values
    my $was_data = 0;
    for ($i = 0; defined($image_fields6[$i]); $i++) {
      my $field_name = $image_fields6[$i];
      if (defined($save_image_data{$field_name})) {
        $query .= ", " if ($was_data);
        $was_data = 1;
        my $value = $save_image_data{$field_name};
        if (pdb_is_numeric_field($field_name)) {
          # Strip non-digits
          $value =~ s/[^\d]//g;
          if ($value eq '') {
            # no data is NULL in SQL
            $query .= "$field_name=NULL";
          } else {
            # data is set without quotes
            $query .= "$field_name=$value";
          }
        } elsif (pdb_is_date_time_field($field_name)) {
          # Date time fields without a value are saved as NULL
          if (!defined($value) || ($value eq "")) {
            $query .= "$field_name=NULL";
          } else {
            $value = psql_encode($value);
            $query .= "$field_name='$value'";
          }
        } else {
          # encode and save as string
          $value = psql_encode($value);
          $query .= "$field_name='$value'";
        }
      }
    }
    $query .= "$end;";
    psql_command($query);
    if ($cur_image eq $cur_save_image) {
      $cur_image = "";
    }
  }
  $cur_save_image = "";
  $cur_image_changed = 0;
}

sub pdb_clear_image {
  $cur_image = "";
  $cur_save_image = "";
  $cur_image_changed = 0;
}

sub pdb_rename_image {
  my $old_imageid = $_[0];
  my $new_imageid = $_[1];

  my $query = "UPDATE images SET ";
  my $value = psql_encode($new_imageid);
  $query .= "imageid='$value' WHERE ";
  $value = psql_encode($old_imageid);
  $query .= "imageid='$value';";

  psql_command($query);
}

sub pdb_open_set {
  my $setid = $_[0];

  # Reset existing set data
  %save_set_data = ();

  pdb_set_info($setid);
  my $i;
  for ($i = 0; defined($set_fields5[$i]); $i++) {
    $save_set_data{$set_fields5[$i]} = $set_data{$set_fields5[$i]};
  }
  $cur_save_set = $setid;
  $save_set_data{$set_fields5[0]} = $setid;
}

sub pdb_set_setsortid {
  $save_set_data{"sortid"} = $_[0];
}

sub pdb_set_setdatetime {
  $save_set_data{"datetime"} = $_[0];
}

sub pdb_set_settitle {
  $save_set_data{"title"} = $_[0];
}

sub pdb_set_setdescription {
  $save_set_data{"description"} = $_[0];
}

sub pdb_set_setcomment {
  $save_set_data{"comment"} = $_[0];
}

sub pdb_set_setcategory {
  if (defined($_[0])
    && ($_[0] ne "")) {
    $save_set_data{"category"} = $_[0];
  }
}

sub pdb_set_setcopyright {
  $save_set_data{"copyright"} = $_[0];
}

sub pdb_set_setyear {
  $save_set_data{"year"} = $_[0];
}

sub pdb_set_setstatus {
  $save_set_data{"status"} = $_[0];
}

sub pdb_set_setgroupid {
  $save_set_data{"groupId"} = $_[0];
}

sub pdb_close_set {
  if ($cur_save_set ne "") {
    my $query = "SELECT setid FROM sets WHERE setid='$cur_save_set'";
    my $end = "";
    psql_command($query);
    my $record = psql_next_record(psql_iterator());
    if (!defined($record)) {
      $query = "INSERT INTO sets SET ";
    } else {
      $query = "UPDATE sets SET ";
      $end = " WHERE setid = '$cur_save_set'";
    }
    for ($i = 0; defined($set_fields5[$i]); $i++) {
      $query .= "," if ($i);
      my $value = psql_encode($save_set_data{$set_fields5[$i]});
      if (!defined($value)) {
        print
          "WARNING: Query $query, field $i ($set_fields5[$i]), no defined value\n";
        $value = '';
      }
      $query .= " $set_fields5[$i]='$value' ";
    }
    $query .= "$end;";
    psql_command($query);
  }
  $cur_save_set = "";
}

sub pdb_create_basesortid {
  my $setid = $_[0];
  my $sortid = "";
  my $year = pcom_get_year($setid);

  # Start of the sort ID is the year
  $sortid = $year;

  # Second part is the type
  # use 'a' for regular, 'b' for digital, 'c' for Frank and Mark,
  # 'd' for dad's, 'e' for Theo's and 'f' for 'special'
  if ($setid =~ /^\d\d\d$/) {
    $sortid .= "a";
  } elsif ($setid =~ /^\d\d\d\d\d\d\d\d$/) {
    $sortid .= "b";
  } elsif ($setid =~ /^[fm]\d\d$/) {
    $sortid .= "c";
  } elsif ($setid =~ /^[adp]\d\d$/) {
    $sortid .= "d";
  } elsif ($setid =~ /^t\d\d$/) {
    $sortid .= "e";
  } elsif ($setid =~ /^x\d\d$/) {
    $sortid .= "g";
  } else {
    $sortid .= "z";
  }

  return $sortid;
}

sub pdb_create_setsortid {
  my $setid = $_[0];
  my $sortid = pdb_create_basesortid($setid);
  $sortid .= $setid;

  return $sortid;
}

#
# Fix the image ID to represent the REAL time rather than the
# local time, based on the timezone and "daylight savings time"
# information. This is used in the sort ID calculation only
#
sub pdb_fix_imageid {
  my $imageid = $_[0];
  my $timezone = $_[1];
  my $dst = $_[2];

  if ($imageid =~ /^(\d\d\d\d)(\d\d)(\d\d)-(\d\d)(\d\d)(\d\d)(\w?)$/) {
    my $year = $1;
    my $month = $2;
    my $day = $3;
    my $hour = $4;
    my $minute = $5;
    my $second = $6;
    my $suffix = $7;

    if ($timezone =~ /^\+(\d\d):(\d\d)$/) {
      $hour -= $1;
      $minute -= $2;
    } elsif ($timezone =~ /^\-(\d\d):(\d\d)$/) {
      $hour += $1;
      $minute += $2;
    }

    if ($dst eq "Yes") {
      $hour -= 1;
    }

    while ($minute > 59) {
      $hour++;
      $minute -= 60;
    }
    while ($minute < 0) {
      $hour--;
      $minute += 60;
    }
    while ($hour > 23) {
      $day++;
      $hour -= 24;
    }
    while ($hour < 0) {
      $day--;
      $hour += 24;
    }
    if ($day < 1) {
      $month--;
      $day += 31;
      if ($month == 2) {
        if ((4 * int($year / 4)) == $year) {
          # leap year; February has 29 days
          $day -= 2;
        } else {
          # non-leap year: February has 28 days
          $day -= 3;
        }
      } elsif (($month == 4)
        || ($month == 6)
        || ($month == 9)
        || ($month == 11)) {
        # 30-day month
        $day -= 1;
      } elsif ($month == 0) {
        # back one year
        $year--;
        $month += 12;
      }
    }

    # Got the corrected timestamp; now re-build the image ID
    $imageid = $year;
    $imageid .= "0" if ($month < 10);
    $imageid .= int($month);
    $imageid .= "0" if ($day < 10);
    $imageid .= int($day);
    $imageid .= "-";
    $imageid .= "0" if ($hour < 10);
    $imageid .= int($hour);
    $imageid .= "0" if ($minute < 10);
    $imageid .= int($minute);
    $imageid .= $second;
    $imageid .= $suffix;
  }
  return $imageid;
}

sub pdb_create_sortid {
  my $imageid = $_[0];
  my $timezone = $_[1];
  my $dst = $_[2];
  if (!defined($timezone)) {
    $timezone = "+00:00";
  }
  if (!defined($dst) || !($dst eq "Yes")) {
    $dst = "No";
  }
  my $setid = pcom_get_set($imageid);
  if ($setid eq "") {
    $setid = $imageid;
  }
  my $sortid = pdb_create_basesortid($setid);

  $sortid .= pdb_fix_imageid($imageid, $timezone, $dst);

  return $sortid;
}

sub pdb_get_latest {
  my $limit = $_[0];
  my $cursor = $_[1];

  if ($cursor =~ /[^\w'\-:, \(\)\.]/) {
    # Cursor comes from the URL; if any invalid characters, wipe it out
    $cursor = "";
  }

  if (!defined($limit)) {
    $limit = 50;
  }
  my $query = "";
  my $result = "";

  my $categoryFilter = "";
  my $categories = put_types();
  while ($categories ne "") {
    $categoryFilter .= " OR " if ($categoryFilter ne "");
    if ($categories =~ s/^(.)//) {
      $categoryFilter .= "category='$1'";
    }
  }
  $query .= "SELECT * FROM images WHERE ";
  if ($categoryFilter ne "") {
    $query .= "($categoryFilter) ";
  }
  if ($cursor ne "") {
    if ($categoryFilter ne "") {
      $query .= "AND ";
    }
    $query .= "((addedDateTime, sortId) < $cursor) "
  }
  $query .="ORDER BY addedDateTime DESC, sortId DESC "
    . "LIMIT $limit";

  psql_command($query) || return 0;
  my $iterator = psql_iterator();
  my $record;
  my $isFirst = 1;
  $result .= "[";
  while (defined($record = psql_next_record($iterator))) {

    my $imageId = psql_get_field(0, "imageid", $record);
    my $sortId = psql_get_field(0, "sortid", $record);
    my $title = psql_get_field(0, "title", $record);
    my $description = psql_get_field(0, "description", $record);
    my $dateTime = psql_get_field(0, "datetime", $record);
    my $persons = psql_get_field(0, "persons", $record);
    my $location = psql_get_field(0, "location", $record);
    my $copyright = psql_get_field(0, "copyright", $record);
    my $category = psql_get_field(0, "category", $record);
    my $type = psql_get_field(0, "type", $record);
    my $latlong = psql_get_field(0, "latlong", $record);
    my $year = psql_get_field(0, "year", $record);
    my $quality = psql_get_field(0, "quality", $record);
    my $editedWidth = psql_get_field(0, "editedWidth", $record);
    my $editedHeight = psql_get_field(0, "editedHeight", $record);
    my $addedDateTime = psql_get_field(0, "addedDateTime", $record);

    $result .= ", " if (!$isFirst);
    $result .= "{";
    for (my $i = 0; defined($image_fields6[$i]); $i++) {
      my $field = $image_fields6[$i];
      my $value = psql_get_field(0, $field, $record);
      $result .= ",\n" if ($i);
      $result .= json_out($field, $value);
    }
    $result .= "}\n";
    $isFirst = 0;
  }
  $result .= "]";

  return $result;
}

# ------------------------------------------------------------
# Implement the iterator functionality
# ------------------------------------------------------------

my @iter_sortid = ();
my @iter_type = ();
my @iter_filter = ();
my @iter_subfilter = ();
my @iter_limit = ();
my @iter_page = ();
my @iter_count = ();
my @iter_result = ();

sub pdb_iter_new {
  my $imageID = $_[0];
  my $limit = $_[1];
  my $page = $_[2];

  if (!defined($limit)) {
    $limit = 1;
  }
  if (!defined($page)) {
    $page = 0;
  }

  my $i = 0;

  while (defined($iter_type[$i]) && ($iter_type[$i] ne "free")) {
    $i++;
  }

  $iter_type[$i] = "image";
  $iter_sortid[$i] = "";

  if (defined($imageID)) {
    my $sortid = pdb_get_sortid($imageID);
    if (!defined($sortid) || ($sortid eq "")) {
      $sortid = pdb_create_sortid($imageID);
      if ($sortid =~ /^(\d\d\d\d\w)(\d\d\d\d)(\d\d)(\d\d)(.*)$/) {
        my $part1 = $1;
        my $year = $2;
        my $month = $3;
        my $day = $4;
        my $rest = $5;
        $day--;
        if ($day < 1) {
          $month--;
          if ($month == 2) {
            $day = 28;
          } elsif (($month == 4)
            || ($month == 6)
            || ($month == 9)
            || ($month == 11)) {
            $day = 30;
          } else {
            $day = 31;
          }
          if ($day < 10) {
            $day = '0' . int($day);
          }
          if ($month < 1) {
            $year--;
            $month = 12;
          } elsif ($month < 10) {
            $month = '0' . int($month);
          }
        } elsif ($day < 10) {
          $day = '0' . int($day);
        }
        $sortid = $part1 . $year . $month . $day . $rest;
      }
      pcom_log($PCOM_DEBUG, "Created sortid $sortid for imageid $imageID");
    }
    $iter_sortid[$i] = $sortid;
  }
  $iter_filter[$i] = "";
  $iter_subfilter[$i] = "";
  $iter_limit[$i] = $limit;
  $iter_page[$i] = $page;
  $iter_count[$i] = 0;
  my @result = ();
  $iter_result[$i] = [@result];

  return $i;
}

sub pdb_iter_done {
  my $iter = $_[0];
  if (defined($iter_type[$iter]) && ($iter_type[$iter] eq "image")) {
    $iter_type[$iter] = "free";
    my @result = ();
    $iter_result[$iter] = [@result];
    $iter_sortid[$iter] = "";
  }
}

sub pdb_iter_set_new {
  my $setid = $_[0];
  my $limit = $_[1];
  if (!defined($limit)) {
    $limit = 1;
  }
  my $i = 0;

  while (defined($iter_type[$i]) && ($iter_type[$i] ne "free")) {
    $i++;
  }

  $iter_type[$i] = "set";
  $iter_sortid[$i] = "";

  if (defined($setid)) {
    my $sortid = pdb_get_setsortid($setid);
    if (!defined($sortid) || ($sortid eq "")) {
      $sortid = pdb_create_setsortid($setid);
      pcom_log($PCOM_DEBUG, "Created sortid $sortid for setid $setid");
    }
    $iter_sortid[$i] = $sortid;
    pcom_log($PCOM_DEBUG, "Set iter[$i] to $sortid");
  }
  $iter_filter[$i] = "";
  $iter_subfilter[$i] = "";
  $iter_limit[$i] = $limit;
  $iter_count[$i] = 0;
  my @result = ();
  $iter_result[$i] = [@result];

  return $i;
}

sub pdb_iter_set_done {
  my $iter = $_[0];

  if (defined($iter_type[$iter]) && ($iter_type[$iter] eq "set")) {
    $iter_type[$iter] = "free";
    my @result = ();
    $iter_result[$iter] = [@result];
    $iter_sortid[$iter] = "";
  }
}

# add a filter to only allow the selected categories. The categories
# are given as a string, and any category matches
sub pdb_iter_filter_category {
  my $iter = $_[0];
  my $categories = $_[1];

  # If no categories given, we're done
  return if ($categories eq "");

  # Add logical "and" with previous filters
  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }

  if ($categories =~ /^\w$/) {
    $iter_filter[$iter] .= "category='$categories' ";
  } else {

    # Must be multiple categories
    $iter_filter[$iter] .= "(";
    while ($categories =~ s/(\w)//) {
      $iter_filter[$iter] .= " category='$1'";
      $iter_filter[$iter] .= " OR " if ($categories ne "");
    }
    $iter_filter[$iter] .= ")";
  }
}

sub pdb_iter_filter_status {
  my $iter = $_[0];
  my $status = $_[1];

  # If no categories given, we're done
  return if ($status eq "");

  # Add logical "and" with previous filters
  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }

  $iter_filter[$iter] .= "status='$status' ";
}

sub pdb_iter_filter_min_quality {
  my $iter = $_[0];
  my $quality = $_[1];

  if ($iter_type[$iter] eq "set") {
    # Add logical "and" with previous subfilters
    if ($iter_subfilter[$iter] ne "") {
      $iter_subfilter[$iter] .= " AND ";
    }
    $iter_subfilter[$iter] .= "quality >= '$quality' ";
  } else {
    # Add logical "and" with previous filters
    if ($iter_filter[$iter] ne "") {
      $iter_filter[$iter] .= " AND ";
    }
    $iter_filter[$iter] .= "quality >= '$quality' ";
  }
}

sub pdb_iter_filter_max_quality {
  my $iter = $_[0];
  my $quality = $_[1];

  if ($iter_type[$iter] eq "set") {
    # Add logical "and" with previous sub filters
    if ($iter_subfilter[$iter] ne "") {
      $iter_subfilter[$iter] .= " AND ";
    }
    $iter_subfilter[$iter] .= "quality <= '$quality' ";
  } else {
    # Add logical "and" with previous filters
    if ($iter_filter[$iter] ne "") {
      $iter_filter[$iter] .= " AND ";
    }
    $iter_filter[$iter] .= "quality <= '$quality' ";
  }
}

sub pdb_iter_filter_persons {
  my $iter = $_[0];
  my $person_filter = $_[1];
  if ($person_filter =~ /^\(.*\)$/) {
    # proper SQL list format
    if ($iter_filter[$iter] ne "") {
      $iter_filter[$iter] .= " AND ";
    }
    $iter_filter[$iter] .= "imageid in $person_filter ";
  } else {
    print "<br/>Invalid filter: $person_filter\n";
  }
}

sub pdb_iter_filter_year {
  my $iter = $_[0];
  my $year = $_[1];

  # Add logical "and" with previous filters
  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "year = '$year' ";
}

sub pdb_iter_filter_tags {
  my $iter = $_[0];
  my $tags_filter = $_[1];

  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "imageid in ($tags_filter)";
}

sub pdb_iter_filter_setid {
  my $iter = $_[0];
  my $setid = $_[1];

  # Add logical "and" with previous filters
  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "setid = '$setid' ";
}

sub pdb_iter_filter_year_range {
  my $iter = $_[0];
  my $year1 = $_[1];
  my $year2 = $_[2];

  # Add logical "and" with previous filters
  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "year >= '$year1' AND year <= '$year2'";
}

sub pdb_iter_filter_title {
  my $iter = $_[0];
  my $text = $_[1];

  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "title like '\%$text\%' ";
}

sub pdb_iter_filter_descr {
  my $iter = $_[0];
  my $text = $_[1];

  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "description like '\%$text\%' ";
}

sub pdb_iter_filter_keyword {
  my $iter = $_[0];
  my $text = $_[1];

  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "(description like '\%$text\%' ";
  $iter_filter[$iter] .= "OR title like '\%$text\%') ";
}

sub pdb_iter_filter_comment {
  my $iter = $_[0];
  my $text = $_[1];

  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "comment like '\%$text\%' ";
}

# Select only free-form photos
sub pdb_iter_filter_freeform {
  my $iter = $_[0];

  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ";
  }
  $iter_filter[$iter] .= "(orientation = '$PCOM_FREEFORM' ";
  $iter_filter[$iter] .= "OR orientation = '$PCOM_FREEFORM_P' ";
  $iter_filter[$iter] .= "OR orientation = '$PCOM_FREEFORM_L') ";
}

sub pdb_iter_filter_sql {
  my $iter = $_[0];
  my $sql = $_[1];

  # This function is called internally and we trust that the SQL passed in is
  # valid
  if ($iter_filter[$iter] ne "") {
    $iter_filter[$iter] .= " AND ($sql)";
  } else {
    $iter_filter[$iter] = $sql;
  }
}

sub pdb_iter_cursor {
  my $iter = $_[0];
  my $cursor = $_[1];

  # Use the sort ID we already use for getting the next/previous
  # to implement the cursor functionality
  $iter_sortid[$iter] = $cursor;
}

sub pdb_do_iter {
  my $iter = $_[0];
  my $query = $_[1];

  my $result = "";

  if (!defined($iter_type[$iter]) || ($iter_type[$iter] eq "free")) {
    return "";
  }

  my $field = "";
  if ($iter_type[$iter] eq "image") {
    $field = "imageid";
  } else {
    $field = "setid";
  }

  # Check if we already have some results. Reuse those results if
  # possible
  my $resultref = $iter_result[$iter];
  $result = $$resultref[$iter_count[$iter]++];
  if (defined($result)) {
    return $result;
  }

  # We don't have any results. Do the query and remember the results
  # that we get back.
  psql_command($query);
  my $pit = psql_iterator();
  my $record = psql_next_record($pit);
  my $count = 0;
  @result = ();
  $result[0] = "";

  while (defined($record)) {
    my $value = psql_get_field(0, $field, $record);
    last if (!defined($value));
    $result[$count++] = $value;
    $iter_sortid[$iter] = psql_get_field(1, "sortid", $record);
    $record = psql_next_record($pit);
  }
  $iter_result[$iter] = [@result];
  $iter_count[$iter] = 1;

  # Return the first result we got;
  return $result[0];
}

sub pdb_iter_debug {
  my $i = 0;

  while (defined($iter_type[$i]) && ($iter_type[$i] ne "free")) {
    print "iter_type[$i] is $iter_type[$i]\n";
    print "iter_result[$i] is $iter_result[$i]\n";
    my $resultref = $iter_result[$i];
    my $j = 0;
    while (defined($$resultref[$j])) {
      print "  result[$j] is $$resultref[$j]\n";
      $j++;
    }
    print "iter_count[$i] is $iter_count[$i]\n";
    $i++;
  }
}

sub pdb_iter_count {
  my $iter = $_[0];
  my $query = "";

  if ($iter_type[$iter] eq "image") {
    $query = "SELECT COUNT(*) FROM images ";
  } else {
    $query = "SELECT COUNT(*) FROM sets ";
  }

  if (defined($iter_sortid[$iter]) && $iter_sortid[$iter] ne "") {
    if ($iter_count[$iter] > 0) {
      # We already have results; next result should be
      # AFTER current one
      $query .= "WHERE sortid > '$iter_sortid[$iter]' ";
    } else {
      # We don't have results yet; next result should
      # include the starting position
      $query .= "WHERE sortid >= '$iter_sortid[$iter]' ";
    }
    if ($iter_filter[$iter] ne "") {
      $query .= "AND $iter_filter[$iter] ";
    }
  } elsif ($iter_filter[$iter] ne "") {
    pcom_log($PCOM_DEBUG, "iter[$iter] is not defined");
    $query .= "WHERE $iter_filter[$iter]";
  }

  psql_command($query);
  my $pit = psql_iterator();
  my $record = psql_next_record($pit);
  my $count = psql_get_field(0, "COUNT(*)", $record);

  return $count;
}

sub pdb_iter_next {
  my $iter = $_[0];
  my $query = "";

  if ($iter_type[$iter] eq "image") {
    $query = "SELECT imageid, sortid FROM images ";
  } else {
    $query = "SELECT setid, sortid FROM sets ";
  }

  if (defined($iter_sortid[$iter]) && $iter_sortid[$iter] ne "") {
    if ($iter_count[$iter] > 0) {
      # We already have results; next result should be
      # AFTER current one
      $query .= "WHERE sortid > '$iter_sortid[$iter]' ";
    } else {
      # We don't have results yet; next result should
      # include the starting position
      $query .= "WHERE sortid >= '$iter_sortid[$iter]' ";
    }
    if ($iter_filter[$iter] ne "") {
      $query .= "AND $iter_filter[$iter] ";
    }
  } elsif ($iter_filter[$iter] ne "") {
    pcom_log($PCOM_DEBUG, "iter[$iter] is not defined");
    $query .= "WHERE $iter_filter[$iter] ";
  }

  # Pagination is used in the photoapp API only
  if (defined($iter_page[$iter]) && ($iter_page[$iter] > 0)) {
    # retrieving second page or later
    my $skip = $iter_page[$iter] * $iter_limit[$iter];
    $query .= "ORDER BY sortid LIMIT $skip,$iter_limit[$iter]";
  } else {
    $query .= "ORDER BY sortid LIMIT $iter_limit[$iter]";
  }

  return pdb_do_iter($iter, $query);
}

sub pdb_iter_previous {
  my $iter = $_[0];
  my $query = "";

  if ($iter_type[$iter] eq "image") {
    $query = "SELECT imageid, sortid FROM images ";
  } else {
    $query = "SELECT setid, sortid FROM sets ";
  }
  if (defined($iter_sortid[$iter]) && $iter_sortid[$iter] ne "") {
    $query .= "WHERE sortid < '$iter_sortid[$iter]' ";
    if ($iter_filter[$iter] ne "") {
      $query .= "AND $iter_filter[$iter] ";
    }
  } elsif ($iter_filter[$iter] ne "") {
    $query .= "WHERE $iter_filter[$iter] ";
  }
  $query .= "ORDER BY sortid DESC LIMIT 1";

  return pdb_do_iter($iter, $query);
}

my $filter = "";

sub pdb_filter_category {
  my $categories = $_[0];

  # If no categories given, we're done
  return if ($categories eq "");

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }

  if ($categories =~ /^\w$/) {
    $filter .= "category='$categories' ";
  } else {

    # Must be multiple categories
    $filter .= "(";
    while ($categories =~ s/(\w)//) {
      $filter .= " category='$1'";
      $filter .= " OR " if ($categories ne "");
    }
    $filter .= ") ";
  }
}

sub pdb_filter_min_quality {
  my $quality = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "quality >= '$quality' ";
}

sub pdb_filter_max_quality {
  my $quality = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "quality <= '$quality' ";
}

sub pdb_filter_range_start {
  my $start = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "imageid >= '$start' ";
}

sub pdb_filter_range_end {
  my $end = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "imageid <= '$end' ";
}

sub pdb_filter_descr {
  my $text = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "description like '\%$text\%' ";
}

sub pdb_filter_title {
  my $text = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "title like '\%$text\%' ";
}

sub pdb_filter_comment {
  my $text = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "comment like '\%$text\%' ";
}

sub pdb_filter_year {
  my $year = $_[0];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "year = '$year' ";
}

sub pdb_filter_tags {
  my $tags = $_[0];

  if ($filter ne "") {
    $filter .= " AND ";
  }
  $filter .= "imageid in ($tags_filter)";
}

sub pdb_filter_year_range {
  my $year1 = $_[0];
  my $year2 = $_[1];

  # Add logical "and" with previous filters
  if ($filter ne "") {
    $filter .= "AND ";
  }
  $filter .= "year >= '$year1' AND year <= '$year2'";
}

# The filter passed in is the one returned from ppers_get_filter
sub pdb_filter_persons {
  my $person_filter = $_[0];
  if ($person_filter =~ /^\(.*\)$/) {

    # proper SQL list format
    if ($filter ne "") {
      $filter .= "AND ";
    }
    $filter .= "imageid in $person_filter ";
  } else {
    print "<br/>Invalid filter: $person_filter\n";
  }
}

sub pdb_year_exists {
  my $year = $_[0];
  my $query = "SELECT setid FROM sets WHERE year = '$year' LIMIT 1";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  if (!defined($record)) {
    return 0;
  }
  my $field = psql_get_field(0, "setid", $record);
  return (defined($field) && ($field ne ""));
}

sub pdb_image_count {
  my $query = "SELECT COUNT(imageid) FROM images";
  if ($filter ne "") {
    $query .= " WHERE $filter";
  }
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  return psql_get_field(0, "COUNT(imageid)", $record);
}

sub pdb_trash_image {
  my $imageid = $_[0];

  my $query = "DELETE FROM images WHERE imageid = '$imageid'";
  psql_command($query);

  # Also delete any favorites associated with this photo
  $query = "DELETE FROM favorites WHERE imageId = '$imageid'";
  psql_command($query);
}

#
# Adding the delete set function, but only allowing a set to be
# deleted if there are no images...
#
sub pdb_delete_set_if_empty {
  my $setid = $_[0];

  my $query = "DELETE FROM sets WHERE (setid='$setid') "
    . "AND NOT EXISTS (SELECT * FROM images WHERE setid = '$setid') ";
  psql_command($query);
}

# During synchronization, have a set delete that does NOT delete the
# underlying images. This will allow images to still exist (albeit
# unreachable) in the backup when they are accidentally deleted.
sub pdb_delete_set_sync {
  my $setid = $_[0];
  my $query = "DELETE FROM sets WHERE setid='$setid'";
  psql_command($query);
}

sub pdb_random_image {
  my $query = "SELECT imageid FROM images";
  if ($filter ne "") {
    $query .= " WHERE $filter";
  }
  $query .= " ORDER BY RAND() LIMIT 1";
  psql_command($query) || return "";
  my $record = psql_next_record(psql_iterator());
  return psql_get_field(0, "imageid", $record);
}

sub pdb_set_has_latlong {
  my $setid = $_[0];

  my $query = "SELECT imageid FROM images";
  if ($filter eq "") {
    $query .= " WHERE latlong != ''";
  } else {
    $query .= " WHERE $filter AND latlong != ''";
  }
  $query .= " LIMIT 1";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  return defined(psql_get_field(0, "imageid", $record));
}

# Return the latest (newest) set from the digital photos
sub pdb_latest_set {
  my $query = "SELECT setid FROM sets WHERE LENGTH(setid) = 8 ";
  $query .= "AND setid < '21000000' ORDER BY setid DESC LIMIT 1";
  if (psql_command($query)) {
    my $record = psql_next_record(psql_iterator());
    return psql_get_field(0, "setid", $record);
  }
  return "";
}

# dump the contents of the database to standard output
sub pdb_dump_tables {
  my $setid = $_[0];
  if (defined($setid)) {
    psql_dump_table("sets", -1, \@set_fields5, $setid);
    psql_dump_table("images", -1, \@image_fields6, $setid);
  } else {
    psql_dump_table("images", 1, \@image_fields6);
    print
      "CREATE INDEX setcat ON images (setid(8), category(3), imageid(16));\n";
    psql_dump_table("sets", 1, \@set_fields5);
  }
  return "OK";
}

sub pdb_dump_set {
  my $setid = $_[0];

  psql_dump_records("images", "setid='$setid'", \@image_fields6);
  psql_dump_records("sets", "setid='$setid'", \@set_fields5);

  return "OK";
}

sub pdb_get_image_data {
  my $imageid = $_[0];
  my $result = "";

  if (pdb_image_info($imageid)) {
    my $i;
    for ($i = 0; defined($image_fields6[$i]); $i++) {
      $result .= ", " if ($i);
      my $field_name = $image_fields6[$i];
      my $value = $image_data{$field};
      if (pdb_is_numeric_field($field_name)) {
        # Strip all non-number characters.
        # After stripping non-numbers, what remains doesn't have to be encoded
        $value =~ s/[^\d]//g;
        $result .= "$field=$value";
      } else {
        $result .= "$field='" . psql_encode($value) . "'";
      }
    }
  }
  return $result;
}

sub pdb_get_image_data_json {
  my $imageId = $_[0];
  my $result = "";

  if (pdb_image_info($imageid)) {
    my $i;
    for ($i = 0; defined($image_fields6[$i]); $i++) {
      $result .= ",\n" if ($i);
      my $field = $image_fields6[$i];
      my $value = $image_data{$field};
      # For JSON data, need to escape any double quote in the data by preceding
      # it with a backslash. Also handle the &quot; values that may be in the
      # database to escape double quotes;
      $value =~ s/"/&quot;/gs;
      $value =~ s/&quot;/\\"/gs;
      $result .= "\"$field\": \"$value\"";
      if ($field eq "imageid") {
        # Also provide the image ID with capitalization
        $result .= ",\n";
        $result .= "\"imageId\": \"$value\"";
      } elsif ($field eq "sortid") {
        # Also provide the sort ID with capitalization
        $result .= ",\n";
        $result .= "\"sortId\": \"$value\"";
      } elsif ($field eq "setid") {
        # Also provide the image ID with capitalization
        $result .= ",\n";
        $result .= "\"setId\": \"$value\"";
      }
    }
  }

  my $userId = pusr_get_userid();
  if (defined($userId) && ($userId ne "")) {
    my $favorite = pdb_is_favorite($imageId, $userId);
    if ($favorite) {
      $result .= ",\n\"favorite\":\"$favorite\"";
    }
  }

  return $result;
}

sub pdb_get_set_data {
  my $setid = $_[0];
  my $result = "";

  if (pdb_set_info($setid)) {
    my $i;
    for ($i = 0; defined($set_fields5[$i]); $i++) {
      $result .= ", " if ($i);
      my $field = $set_fields5[$i];
      $result .= "$field='" . psql_encode($set_data{$field}) . "'";
    }
  }
  return $result;
}

sub pdb_get_set_data_json {
  my $setid = $_[0];
  my $result = "";

  if (pdb_set_info($setid)) {
    my $i;
    for ($i = 0; defined($set_fields5[$i]); $i++) {
      $result .= ",\n" if ($i);
      my $field = $set_fields5[$i];
      my $value = $set_data{$field};
      # For JSON data, need to escape any double quote in the data by preceding
      # it with a backslash. Also handle the &quot; values that may be in the
      # database to escape double quotes;
      $value =~ s/"/&quot;/gs;
      $value =~ s/&quot;/\\"/gs;
      $result .= "\"$field\": \"$value\"";
      if ($field eq "setid") {
        # also provide the set ID with the new folderId name
        $result .= ",\n";
        $result .= "\"folderId\": \"$value\"";
      }
    }
  }
  return $result;
}

# Return all the years in the database
sub pdb_get_years {
  my $query = "SELECT DISTINCT year FROM sets ORDER BY year";
  my @result = ();
  my $count = 0;

  psql_command($query);
  my $iterator = psql_iterator();
  my $record = psql_next_record($iterator);
  while (defined($record)) {
    my $year = psql_get_field(0, "year", $record);
    $result[$count++] = $year;
    $record = psql_next_record($iterator);
  }

  return \@result;
}

# Return all the non-private and non-blank sets in a year
sub pdb_get_year_sets {
  my $year = $_[0];
  my $query = "SELECT DISTINCT setid FROM sets ";
  $query .= "WHERE year='" . psql_encode($year) . "' ";
  $query .= "AND category !='" . psql_encode($PCOM_PRIVATE) . "' ";
  $query .= "AND category !='" . psql_encode($PCOM_NEW) . "' ";
  $query .= "ORDER BY setid";
  my @result = ();
  my $count = 0;

  psql_command($query);
  my $iterator = psql_iterator();
  my $record = psql_next_record($iterator);
  while (defined($record)) {
    my $setid = psql_get_field(0, "setid", $record);
    $result[$count++] = $setid;
    $record = psql_next_record($iterator);
  }

  return \@result;
}

# Return all the images in a set
sub pdb_get_set_images {
  my $setid = $_[0];
  my $query = "SELECT DISTINCT imageid FROM images ";
  $query .= "WHERE setid='" . psql_encode($setid) . "' ";
  $query .= "AND category !='" . psql_encode($PCOM_PRIVATE) . "' ";
  $query .= "AND category !='" . psql_encode($PCOM_NEW) . "' ";
  $query .= "ORDER BY imageid";
  my @result = ();
  my $count = 0;

  psql_command($query);
  my $iterator = psql_iterator();
  my $record = psql_next_record($iterator);
  while (defined($record)) {
    my $imageid = psql_get_field(0, "imageid", $record);
    $result[$count++] = $imageid;
    $record = psql_next_record($iterator);
  }

  return \@result;
}

sub pdb_get_file_item_hash {
  my $item = $_[0];
  my $fname = $_[1];
  my $do_update = $_[2];
  my $resourceid = "f-$item";

  my $file_hash = phash_get_value($resourceid);

  if ($do_update || $file_hash eq "") {
    my %hash_record = phash_get_resource($resourceid);
    my (
      $dev, $ino, $mode, $nlink, $uid, $gid, $rdev,
      $size, $atime, $mtime, $ctime, $blksize, $blocks
    ) = stat($fname);

    if ( defined($hash_record{"timestamp"})
      && $hash_record{"timestamp"} ne ""
      && $hash_record{"timestamp"} == $mtime) {
      return $file_hash;
    }

    $file_hash = phash_do_hash_file($fname);

    $hash_record{"hash"} = $file_hash;
    $hash_record{"type"} = "file";
    $hash_reccord{"timestamp"} = $mtime;
    phash_set_resource($resourceid, \%hash_record);
  }

  return $file_hash;
}

sub pdb_get_image_hash_text {
  my $image = $_[0];
  my $set = $_[1];
  my $do_update = $_[2];
  my $text = "";

  my $old_hash = phash_get_value("i-$image");

  $database = pdb_get_image_data($image);
  $text .= "database: " . $database . "\n";
  if ($set eq "") {
    # Didn't get the set, extract it from the database info
    if ($database =~ /^imageid='[\w-]+', setid='(\w+)'/) {
      $set = $1;
    }
  }
  my $root = local_photos_directory();

  $item = "tif/$image.nef";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "tif/$image.dng";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "tif/$image.mov";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "tif/$image.tif";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "tif/$image.mp4";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "tif/$image.png";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "tif/$image.gif";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "tif/$image.jpg";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "edited/$image.jpg";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  $item = "edited/$image.mp4";
  if (-f "$root/$set/$item") {
    my $hash = pdb_get_file_item_hash($item, "$root/$set/$item", $do_update);
    $text .= "$item: $hash\n";
  }

  if ($do_update) {
    my $hash = phash_do_hash($text);
    if ($hash ne $old_hash) {
      print "Image $image: $old_hash ==> $hash\n";
      phash_set_value("i-$image", "image", $hash);
    }
  }

  return $text;
}

sub pdb_get_set_hash_text {
  my $setid = $_[0];
  my $do_update = $_[1];

  my $old_hash = phash_get_value("s-$setid");

  my $text = "";
  $text .= "database: " . pdb_get_set_data($setid) . "\n";
  my $images = pdb_get_set_images($setid);
  for (my $i = 0; defined(@$images[$i]); $i++) {
    my $image = @$images[$i];
    my $image_hash = phash_get_value("i-$image");
    if ($do_update) {
      my $image_text = pdb_get_image_hash_text($image, $setid, $do_update);
      $image_hash = phash_do_hash($image_text);
    }
    $text .= "$image: $image_hash\n";
  }

  if ($do_update) {
    my $hash = phash_do_hash($text);
    if ($hash ne $old_hash) {
      print "Set $setid: $old_hash ==> $hash\n";
      phash_set_value("s-$setid", "set", $hash);
    }
  }

  return $text;
}

sub pdb_get_year_hash_text {
  my $year = $_[0];
  my $do_update = $_[1];

  my $old_hash = phash_get_value("y-$year");

  my $text = "";
  my $sets = pdb_get_year_sets($year);
  for (my $i = 0; defined(@$sets[$i]); $i++) {
    my $setid = @$sets[$i];
    my $set_hash = phash_get_value("s-$setid");
    if ($do_update) {
      my $set_text = pdb_get_set_hash_text($setid, $do_update);
      $set_hash = phash_do_hash($set_text);
    }
    $text .= "$setid: $set_hash\n";
  }

  if ($do_update) {
    my $hash = phash_do_hash($text);
    if ($hash ne $old_hash) {
      print "Year $year: $old_hash ==> $hash\n";
      phash_set_value("y-$year", "year", $hash);
    }
  }

  return $text;
}

sub pdb_get_all_years_hash_text {
  my $do_update = $_[0];
  my $text = "";

  my $old_hash = phash_get_value("years");

  my $years = pdb_get_years();

  for (my $i = 0; defined(@$years[$i]); $i++) {
    my $year = @$years[$i];
    my $year_hash = phash_get_value("y-$year");
    if ($do_update) {
      my $year_text = pdb_get_year_hash_text($year, $do_update);
      if ($year_text eq "") {
        # If there is no year info, there shouldn't be a hash for it
        $year_hash = "";
      } else {
        $year_hash = phash_do_hash($year_text);
      }
    }
    if ($year_hash ne "") {
      $text .= "$year: $year_hash\n";
    }
  }

  if ($do_update) {
    my $hash = phash_do_hash($text);
    if ($hash ne $old_hash) {
      print "All years: $old_hash ==> $hash\n";
      phash_set_value("years", "", $hash);
    }
  }

  return $text;
}

sub pdb_sync_image {
  my $setid = $_[0];
  my $imageid = $_[1];
  print "Syncing image $imageid\n";

  my $sync_info = psync_get_image_info($imageid);

  if ($sync_info =~ s/^database: ([^\n]+)\n//) {
    psql_upsert("images", $1);
  }
  while ($sync_info =~ s/^([\w\-\.\/]+): (\w+)\n//) {
    my $fileid = $1;
    my $hash = $2;
    my $root = local_photos_directory();
    my $fname = "$root/$setid/$fileid";

    my $current_hash = phash_get_value("f-$fileid");
    if ($current_hash eq "") {
      # Don't have a hash value yet. However check if the file in question
      # already exists on the file system, and if it does, get the hash from
      # the file. This may save downloading the file
      if (-f $fname) {
        $current_hash = pdb_get_file_item_hash($fileid, $fname, 1);
        if ($current_hash eq $hash) {
          # OK, we have the file with the right hash, so done
          return;
        }
      }
    }
    if ($current_hash ne $hash) {
      psync_retrieve_file($setid, $fileid);
    }
    pdb_get_file_item_hash($fileid, $fname, 1);
  }

  my $text = pdb_get_image_hash_text($imageid, $setid, 0);
  my $new_hash = phash_do_hash($text);
  phash_set_value("i-$imageid", "image", $new_hash);
}

sub pdb_sync_set {
  my $setid = $_[0];
  print "Syncing set $setid\n";

  my $sync_info = psync_get_set_info($setid);

  if ($sync_info =~ s/^database: ([^\n]+)\n//) {
    psql_upsert("sets", $1);
  }
  while ($sync_info =~ s/^([\w\-\.\/]+): (\w+)\n//) {
    my $imageid = $1;
    my $hash = $2;
    my $current_hash = phash_get_value("i-$imageid");
    if ($current_hash ne $hash) {
      print "Image $imageid: $current_hash => $hash\n";
      pdb_sync_image($setid, $imageid);
    }
  }

  my $text = pdb_get_set_hash_text($setid, 0);
  my $new_hash = phash_do_hash($text);

  phash_set_value("s-$setid", "set", $new_hash);
}

sub pdb_sync_year {
  my $year = $_[0];
  my $debug = $_[1];
  if (!defined($debug)) {
    $debug = 0;
  }

  print "Syncing year $year\n";
  my $sync_info = psync_get_year_info($year);

  print "Remote sync info:\n$sync_info\n" if ($debug);

  my %remote_sets = ();
  while ($sync_info =~ s/^(\w+):\s+(\w+)?\n//) {
    my $setid = $1;
    my $hash = $2;
    $remote_sets{$setid}++;

    if (defined($hash)) {
      my $current_hash = phash_get_value("s-$setid");
      if ($current_hash ne $hash) {
        print "Set $setid: $current_hash => $hash\n";
        pdb_sync_set($setid);
      }
    }
  }

  my $local_sets = pdb_get_year_sets($year);
  for (my $i = 0; defined(@$local_sets[$i]); $i++) {
    my $setid = @$local_sets[$i];
    if (!defined($remote_sets{$setid})) {
      print "Remove set $setid\n";
      pdb_delete_set_sync($setid);
    }
  }

  my $text = pdb_get_year_hash_text($year, 0);
  print "Local sync info:\n$text\n" if ($debug);

  my $new_hash = phash_do_hash($text);
  phash_set_value("y-$year", "year", $new_hash);
}

sub pdb_sync_all_years {
  my $debug = $_[0];
  if (!defined($debug)) {
    $debug = 0;
  }
  print "Syncing all years\n";
  my $sync_info = psync_get_all_years_info();

  # It seems there is a year 0 sometimess? If it's there, ignore it
  $sync_info =~ s/^0: \w+\n//;
  while ($sync_info =~ s/^(\d\d\d\d): (\w+)\n//) {
    my $year = $1;
    my $hash = $2;

    my $current_hash = phash_get_value("y-$year");
    if ($current_hash ne $hash) {
      print "Year $year: $current_hash => $hash\n";
      pdb_sync_year($year, $debug);
    }
  }

  my $text = pdb_get_all_years_hash_text(0);
  my $new_hash = phash_do_hash($text);
  phash_set_value("years", "years", $new_hash);
}

# start out with a simple write; long-term, we want full edit ability
sub pdb_write_group {
  my $type = $_[0];
  my $groupId = $_[1];
  my $description = $_[2];

  my $query = "SELECT groupId FROM groups WHERE groupId='$groupId'";
  psql_command($query);
  my $record = psql_next_record(psql_iterator());

  my $end = "";
  if (defined($record)) {
    # exists, update
    $query = "UPDATE groups SET ";
    $end = " WHERE groupId = '$groupId'";
  } else {
    # Add the group
    $query = "INSERT INTO groups SET ";
    $end = "";
  }

  $query .= "groupId='$groupId', ";
  $query .= "type='$type', ";
  $query .= "description='$description' ";
  $query .= $end;

  psql_command($query);
}

sub pdb_get_group_info {
  my $groupId = $_[0];

  my $query = "";
  $query .= "SELECT type, description ";
  $query .= "FROM groups ";
  $query .= "WHERE groupId = '$groupId'";

  psql_command($query);
  my $record = psql_next_record(psql_iterator());
  my $type = psql_get_field(0, "type", $record);
  my $description = psql_get_field(1, "description", $record);

  my @result = ($type, $description);

  return \@result;
}

sub pdb_get_all_potd {
  my $limit = $_[0];
  my $cursor = $_[1];

  if (!defined($limit)) {
    $limit = 50;
  }

  if (!defined($cursor)) {
    $cursor = "";
  } elsif (! ($cursor =~ /^\d\d\d\d-\d\d-\d\d$/)) {
    # Invalid cursor, wipe it out
    $cursor = "";
  }

  my $query =
    " SELECT imageId, potdNr, potdDate, potdDescription FROM images "
    . "WHERE NOT potdDate = '' ";

  if ($cursor ne "") {
    $query .= "AND potdDate > '$cursor' "
  }

  $query .= "ORDER BY potdDate "
    . "LIMIT " . ($limit + 1);

  print "Query: $query\n";
  psql_command($query) || return 0;
  my $iterator = psql_iterator();
  my $record;
  my $result = "[";
  my $count = 0;

  while (($count < $limit) && defined($record = psql_next_record($iterator))) {
    my $imageId = psql_get_field(0, "imageId", $record);
    my $potdNr = psql_get_field(0, "potdNr", $record);
    my $potdDate = psql_get_field(0, "potdDate", $record);
    my $potdDescription = psql_get_field(0, "potdDescription", $record);

    $result .= ", " if ($count);
    $result .= "{\n";
    $result .= pdb_get_image_data_json($imageId) . ",\n";
    $result .= json_out("cursor", "'$potdDate'") . "\n";
    $result .= "}";
    $count++;
  }
  $result .= "],\n";

  if (($count >= $limit) && defined(psql_next_record($iterator))) {
    $result .= "\"hasMore\": true\n";
  } else {
    $result .= "\"hasMore\": false\n";
  }

  return $result;
}

sub pdb_set_potd_data {
  my $imageId = $_[0];
  my $potdNr = $_[1];
  my $potdDate = $_[2];
  my $potdDescription = $_[3];

  # validation of input; prevents the need to encode anything but description.
  # All input is required
  return 0 if (!defined($imageId) || $imageId eq "" || $imageId =~ /[^\w\-]/);
  return 0 if (!defined($potdNr) || $potdNr eq "" || $potdNr =~ /[^\d]/);
  return 0 if (!defined($potdDate) || $potdDate eq "" || $potdDate =~ /[^\d-]/);
  return 0 if (!defined($potdDescription) || $potdDescription eq "");

  # Can't add PotD info to non-existent image
  return 0 if (!pdb_image_exists($imageId));

  pdb_open_image($imageId);
  # set values
  pdb_set_potdNr($potdNr);
  pdb_set_potdDate($potdDate);
  pdb_set_potdDescription($potdDescription);
  pdb_close_image();

  return 1;
}

sub pdb_potd_count {
  my $query = "SELECT COUNT(imageid) FROM images ";
  $query .= "WHERE NOT potdDate = ''";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  return psql_get_field(0, "COUNT(imageid)", $record);
}

sub pdb_is_favorite {
  my $imageId = $_[0];
  my $userId = $_[1];

  # validation of input
  return 0 if ($imageId =~ /[^\w-]/);
  return 0 if ($userId =~ /[^\w]/);

  my $query = "SELECT userId, imageId, type "
    . "FROM favorites "
    . "WHERE userId='$userId' AND imageId='$imageId'";
  psql_command($query) || return 0;
  my $record = psql_next_record(psql_iterator());
  if (defined($record)) {
    return psql_get_field(0, "type", $record);
  }

  return 0;
}

sub pdb_set_favorite {
  my $imageId = $_[0];
  my $userId = $_[1];

  # validation of input
  return if ($imageId =~ /[^\w-]/);
  return if ($userId =~ /[^\w]/);

  if (pdb_is_favorite($imageId, $userId)) {
    return;
  }

  my $now = put_format_timestamp(time());

  my $query = "INSERT INTO favorites SET "
    . "imageId='$imageId', "
    . "userId='$userId', "
    . "type='heart', "
    . "dateTime='$now'";

  psql_command($query);
}

sub pdb_clear_favorite {
  my $imageId = $_[0];
  my $userId = $_[1];

  # validation of input
  return if ($imageId =~ /[^\w-]/);
  return if ($userId =~ /[^\w]/);

  if (!pdb_is_favorite($imageId, $userId)) {
    # nothing to delete
    return;
  }

  my $query = "DELETE FROM favorites "
    . "WHERE userId='$userId' AND imageId='$imageId'";

  psql_command($query);
}

sub pdb_list_favorites {
  my $userId = $_[0];
}

return 1;
