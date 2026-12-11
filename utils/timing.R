# Functions for comparing when stops and collisions happen.
#
# Stops and collisions are on very different scales (about 16,000
# enforcement stops vs 4,500 collisions), so we compare their timing as
# shares: of all stops, what fraction fall on Fridays at 5 p.m., and of all
# collisions, what fraction fall then? Each dataset is spread over the same
# grid of hour-of-day x day-of-week cells, so the two grids can be compared
# cell by cell.
#
# The collision data have no records between midnight and 1 a.m. (a gap in
# the source, see 01_clean.ipynb), so by default hour 0 is left out of both
# datasets.

WEEKDAYS <- c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")


