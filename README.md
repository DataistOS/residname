# ResidName

**ResidName** is a lightweight, fast, cross-platform point-of-sale (POS) receipt and invoice management application built with **Flutter**, powered by the **Upupa (Hodhod)** backend via `upupa_dart`.

---

## Features
- **Fast Barcode Checkout:** Scan or enter product barcodes to fetch items directly from the `products` collection.
- **Real-Time Total Calculation:** Automatically calculates and updates the invoice total as items are added.
- **Dedicated Invoice Storage:** Persists completed receipts—including line items (`items`), total amount (`total_amount`), payment method (`pos`), and status—into the `residname` collection.
- **Sales History:** View previously recorded invoices sorted by creation date.
- **Full Persian Localization:** Right-to-left (RTL) interface styled with the `Vazir` font.
- **Cross-Platform Ready:** Supports Linux, Windows, macOS, Android, iOS, and Web.

---

## Prerequisites
- **Flutter SDK** & **Dart SDK** (`^3.8.1`)
- A running instance of **Upupa (`upupa_backend`)** (default: `http://127.0.0.1:8090`)
- Local access to the **`upupa_dart`** SDK at `../upupa/upupa_dart`

---

## Getting Started

### 1. Environment Configuration
Create or update the `.env` file in the project root with your Upupa server URL:

```env
UPUPA_URL=[http://127.0.0.1:8090](http://127.0.0.1:8090)
UPUPA_TOKEN=