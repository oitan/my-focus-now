# Design

My Focus Now surfaces one task in the same place once a minute. The alert
starts at the physical notch's bounds and animates one shape wider and
deeper to reveal the active task. If no notched screen is connected, a rounded
tab opens just below the menu bar on the display with the pointer.

The app icon pairs a soft white (#F7F5FF) notch silhouette with an azure
to royal blue gradient (#388AFA to #1A40C7). The popover repeats the
icon at the heading, extends cool light and dark surfaces to the native popover edge,
and uses blue for the primary action, editor focus, and completion marks.
System Rounded links the editor and heading to the 15-point banner text.
The expanded notch stays black around the physical cutout and picks up
a subtle blue glow at the bottom.
The menu bar uses the notch silhouette as a system template icon.

The editor owns the center of the popover. Preview and Save sit in one
row below it. A separate footer holds the reminder toggle. A More menu
contains Clear and Quit. Mark done adds the active task to the local
Completed list, accessible beneath the editor.

The attached reminder grows from the screen's top edge with upper curves
that flare into the menu bar, continuous lower corners, and centered task text.
Its width follows the text
within 28 points of either notch edge. It adds 40 points below the cutout,
or 56 for tasks that need a second line. The floating reminder centers a single line and focus glyph
as a group. Text beyond these limits truncates and stays editable in the
menu bar. The banner takes no
mouse or keyboard focus. It disappears after five seconds, with a
short collapse when Reduce Motion is off.
