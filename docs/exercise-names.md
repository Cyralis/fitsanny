# Renaming an exercise

Logs do not keep their own copy of an exercise name. Each logged set points to an exercise row, and that row points to a shared name.

So when you rename an exercise, every past log that uses it shows the new name. The same applies when a training's exercise is changed: the set is updated to point at the new exercise.

This is the current behaviour by design. Renaming is a quick way to fix a typo in an exercise name across your whole history.

Changing it would mean storing the name on each logged set, which needs a database migration. Earlier history that has already been rewritten cannot be recovered.
