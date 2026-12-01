#!/bin/sh
set -eu
set -f   # no glob expansion while splitting
# Deliberately unquoted so the string splits into separate arguments
exec dotnet run $INPUT_ARGS
