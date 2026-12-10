# Room creates WorkManager's database (used by AppUpdater.kt) by reflection. Without
# this, R8 removes the constructor and the release app crashes as soon as it opens.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
