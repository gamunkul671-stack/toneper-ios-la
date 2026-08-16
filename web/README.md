# Tonkeeper Web PWA

Веб-версия главного экрана Tonkeeper. **Все иконки и Lottie берутся из ios-main sources**, не рисуются вручную.

## Запуск

```bash
cd web
pip install -r requirements.txt
python prepare_assets.py
python server.py
```

Или `START.cmd`.

## Откуда берутся ассеты

| UI | iOS source |
|---|---|
| Send | `ic-arrow-up-outline-28.pdf` |
| Receive | `ic-arrow-down-outline-28.pdf` |
| Swap | `ic-swap-horizontal-outline-28.pdf` |
| Stake | `ic-staking-outline-28.pdf` |
| Scan | `ic-qr-viewfinder-thin-28.pdf` |
| History | `ic-clock-outline-28.pdf` (fallback `ic-clock-28.pdf`) |
| Settings | `ic-gear-outline-28.pdf` |
| Tab bar | `LocalPackages/TKUIKit/.../Lottie/*.json` |
| App icon | `Tonkeeper/Resources/Assets.xcassets/ic-logo-128.pdf` |
| TON/USDT | `Tonkeeper/.../CryptoAssets/*.png` |
| GRAM / Battery | `web/user-assets/` (your SVGs, not auto-generated) |
| TonAPI (rates) | `DefaultBootConfiguration.json` → `generated/config/tonapi.json` + `/api/tonapi/*` proxy in `server.py` |

`prepare_assets.py` конвертирует PDF → PNG через **PyMuPDF** (как template icons в iOS).

## iPhone: Add to Home Screen

1. Открой `http://<ip-пк>:8080/` в **Safari**
2. **Поделиться** → **На экран «Домой»** → **Добавить**

## Если png/crypto не генерятся

Некоторые бинарники (`TON.png`, `1024.png`, шрифты) могут быть gitignored/LFS — докачай их из полного репозитория Tonkeeper iOS.
