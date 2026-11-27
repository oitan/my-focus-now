# Design

My Focus Now surfaces one task in the same place once a minute. The alert
uses a black stem aligned with the physical notch and expands down into
a single line of focus text. If no notched screen is connected, a rounded
tab opens just below the menu bar on the display with the pointer.

The banner uses black (#000000), soft white (#F7F5FF) and a white
notch silhouette. The menu bar uses the same silhouette as a template icon. The editor uses neutral system colors,
a softly shaded editing surface, and grayscale controls. System Rounded
links the task editor and its heading to the 15-point banner text.

The editor owns the center of the popover. Preview and Save sit in one
row below it. A separate footer holds the reminder toggle. A More menu
contains Clear and Quit. Mark done adds the active task to the local
Completed list, accessible beneath the editor.

The task and focus glyph are centered as a group. Long text truncates
in the banner and stays editable in the menu bar. The banner takes no
mouse or keyboard focus. It disappears after five seconds, with a
short collapse when Reduce Motion is off.
