@echo off
set "PATH=C:\Users\josel\.local\bin;%PATH%"
cd /d C:\dev\GitHub\inventory-management\server
uv run python main.py
