# The answer key for chart marks

MEASURED (`ChartMarkPositionTests`, 2026-12-13): marks are compared with the gridlines and axis numbers read back from
the file, not with the functions that placed them. That found two faults every other chart test passed: line points
not over their category names, and axis numbers rounded until false. A check built on `chartX` and `chartY` would
have agreed with both.

To read a page: legend swatches are the palette rectangles of 10 by 8 points; a marker circle is four curves whose
end points average to its centre; coordinates are printed with two decimals, so a compared difference is within 0.021.
