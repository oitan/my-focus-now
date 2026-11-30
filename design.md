# Design

My Focus Now surfaces one task in the same place once a minute. The alert
starts at the physical notch's bounds and animates one shape wider and
deeper to reveal the active task. If no notched screen is connected, a rounded
tab opens just below the menu bar on the display with the pointer.

The app icon pairs a soft white (#F7F5FF) notch silhouette with an azure
to royal blue gradient (#388AFA to #1A40C7). The popover repeats the
icon at the heading, uses the native macOS material across the panel and arrow,
and uses blue for the primary action, editor focus, and completion marks.
System Rounded links the editor and heading to the 15-point banner text.
The expanded notch stays black around the physical cutout and picks up
a subtle blue glow at the bottom.
The menu bar uses the notch silhouette as a system template icon.

The editor owns the center of the popover. Preview, Mark done, Put Away,
and Save sit in one row below it. Command-Return saves focus from the
editor. A separate footer holds the reminder toggle. A More menu
contains Clear, Check for Updates, and Quit. An update prompt shows the
release notes and offers Update Now, Later, and Skip This Version.
Mark done adds the active task to Completed. Put Away saves the task for
resuming from the list beneath the editor. Remove deletes a saved task.
Resuming puts away any active
task first. Both lists expand below the header while the popover stays
anchored to the menu bar icon.

The attached reminder grows from the screen's top edge with upper curves
that flare into the menu bar, continuous lower corners, and centered task text.
Its width follows the text
within 28 points of either notch edge. It adds at least 40 points below the
cutout and grows to fit all wrapped task lines. The floating reminder centers
a single line and focus glyph as a group and truncates text that exceeds its
width. The banner takes no
mouse or keyboard focus. It disappears after five seconds, with a
short collapse when Reduce Motion is off.
