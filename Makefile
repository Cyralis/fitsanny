# Pull the app database from a connected Android device or emulator.
# Usage: make download-db
# Make sure to replace 'com.fabs.fitsanny' with your actual app package name.
# The database is saved to 'assets/fitsanny.db'. The pull is written to a
# temporary file first, and only replaces assets/fitsanny.db if adb exits 0.
.PHONY: download-db

DB_TMP := assets/.fitsanny.db.tmp

download-db:
	@if adb exec-out run-as com.fabs.fitsanny cat databases/fitsanny.db > '$(DB_TMP)'; then \
		mv '$(DB_TMP)' assets/fitsanny.db && echo 'Saved database to assets/fitsanny.db'; \
	else \
		status=$$?; rm -f '$(DB_TMP)'; \
		echo 'ERROR: adb failed to pull the database (exit '$$status'). assets/fitsanny.db was not changed.' >&2; \
		exit $$status; \
	fi
