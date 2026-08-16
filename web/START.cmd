@echo off
cd /d "%~dp0"
python -m pip install -r requirements.txt
python prepare_assets.py
python server.py --host 0.0.0.0 --port 8080 --skip-prepare
pause
