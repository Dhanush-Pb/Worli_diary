# Worli Dairy: Daily Milk Subscription App

Three Flutter apps (Consumer, Rider, Admin) on one shared Firebase backend (Firestore, region `asia-south1`). A change made in one app shows up in the other two.

## Links

| Item | Link |
|---|---|
| Consumer APK | [Download Consumer APK](https://drive.google.com/file/d/1k3Qi85ip8TXkvt6siKCDJTqs3m0k4YJC/view?usp=sharing) |
| Rider APK | [Download Rider APK](https://drive.google.com/file/d/1fjkGwiua1hQmCPCoNnqBX8mc6-lHg6Tx/view?usp=sharing) |
| Admin panel (Web) | [Open Admin Web App](https://worli-dairy-app-web.web.app/) |
| Admin panel video | [Watch Admin Panel Demo](https://drive.google.com/file/d/1AFVJCPkgI19RTQOT8HwhLeGfghSzbm2K/view?usp=sharing) |
| Additional demo link | [Open Demo](https://drive.google.com/file/d/1HxThqkPLsLZ26l6YAvWvDlangn8MoadC/view?usp=sharing) |

## Logins (mock OTP for every account: `123456`)

| Role | Account state | Phone | OTP |
|---|---|---|---|
| Consumer | Active subscription, wallet balance | `9999999999` | `123456` |
| Consumer | New account, no subscription | `9123456789` (any unused valid 10 digit number signs up as new) | `123456` |
| Rider | Has a route for today (Demo Rider 1) | `9111111111` | `123456` |
| Admin | Full access | `9000000000` | `123456` |

Other demo accounts: consumers `9888888888`, `9777777777`, `9666666666`, `9555555555`, `9444444444`; riders `9222222222`, `9333333333`.

Razorpay test: UPI `success@razorpay`, or a Razorpay published test card. No real money is used.

## Setup

```bash
flutter pub get
flutter run -t lib/main_consumer.dart
flutter run -t lib/main_rider.dart
flutter run -t lib/main_admin.dart -d chrome
```

Release builds:

```bash
flutter build apk --release -t lib/main_consumer.dart
flutter build apk --release -t lib/main_rider.dart
flutter build web --release -t lib/main_admin.dart
firebase deploy --only hosting
```

Firestore needs the `products`, `offers`, `settings` collections (seeded by `SeedData.run()` from the admin app).

To make the stops for a day, an admin taps **Generate today's deliveries** (or **Generate tomorrow**) on the Today page. The rider's route is then built from active subscriptions, skips, pauses and add-ons.

## Architecture

- **Auth:** mock phone + OTP (`123456`), session stored on the device. Not Firebase Auth.
- **Data:** Firestore collections `users`, `subscriptions`, `subscription_skips`, `deliveries`, `wallet_txns`, `products`, `offers`, `settings`, `recharge_payments`, `complaints`.
- **Logic:** `lib/core/services/api_service.dart` runs the business actions (add-on, subscribe, skip, pause, quantity, recharge credit, mark delivery) straight against Firestore. `AdminController` generates delivery stops.
- **One source of truth:** skipping tomorrow removes that subscription quantity from the day's stop, so the stop leaves the rider's route and the admin demand sheet in the same step.
- **Wallet safety:** a recharge is credited once per Razorpay payment id (`recharge_payments/{paymentId}` checked inside a transaction). A delivery is charged once (the `charged` flag is set inside a transaction, and a repeated status is ignored).
- **Offline (rider):** actions get a `clientActionId`, are stored in a local queue and synced when the network returns. A repeated action does not charge twice.
- **Time:** all dates, the order cutoff and the rider lockout use IST helpers (`ist_time.dart`), not the device time zone. Cutoff and lockout come from `settings/app` and are editable in Admin.
- **Server code:** the repo also has `functions/` (Cloud Functions) with the same actions plus Razorpay order creation and signature verification. It is written but not deployed (see "What I cut").

## Assumptions

- One subscription per customer.
- Add-ons are charged when the rider marks the stop delivered, not when they are added.
- Orders placed before the cutoff apply from tomorrow, and after it from the day after tomorrow. The app says this on the home screen.
- A vacation pause **keeps** the streak (see answer 7). A missed or unpaid delivery resets it.

## Business questions

**1. Skip tomorrow at 8:05 PM.**

The app blocks it and says plainly: "Orders for tomorrow are locked. Changes apply from <day after tomorrow>." The dairy has already planned procurement and packing for tomorrow from the 8:00 PM numbers, and the rider's route is fixed. Allowing a late skip would leave milk packed and unsold. The customer can still skip the day after, or contact support for an exception.

**2. Rider marks Not delivered.**

Wallet: the customer is not charged (no debit is written), or any charge is reversed if one was made. Milk: the unsold units are logged against the route and returned to the hub, where they feed the next day's wastage report and can go to same-day discount sales. Notifications: the customer sees a delivery update with the reason (for example "gate locked"), and a missed-window reason is shown clearly. A not-delivered day also resets the streak, unless the cause was the dairy's own failure.

**3. Offline Delivered at 6:55 AM, synced at 7:20 AM.**

The phone clock cannot be trusted, so the server must decide using its own clock and the action's recorded time. The plan: each queued action keeps its client time and a monotonic offset from the last server time the phone saw. The server accepts it only if the reconstructed time is before the lockout and consistent with the server's receive time (plausible drift), and the stop has GPS and timestamp proof. Otherwise it becomes "missed delivery window" with no charge. In this demo the lockout is checked in the app only (see below).

**4. Better demand estimates.**

Start from active subscriptions, then adjust: remove paused and skipped days, add expected add-ons from past patterns by weekday, and add a share of new sign-ups using the funnel from trial to first delivery. Use the last four same-weekday actuals as a baseline. For festivals (Diwali, Eid, Sankranti), apply uplift factors learned from earlier years and from last year's add-on spike, and raise the buffer for ghee and paneer. Track forecast error per product and tune the buffer, so spoilage and stock-outs both fall.

**5. Biggest wastage reducer.**

The 8:00 PM order lock together with the skip and pause tools. Milk is procured against locked numbers, so what is packed matches what is ordered. Skipping before the cutoff removes the stop and the quantity from the demand sheet, so it is never produced or packed. The load summary then tells the rider exactly what to collect, and missed-window stops are visible so leftover milk is known the same morning.

**6. Top admin metric.**

Not-delivered rate for today (stops not delivered divided by planned stops). It captures the business promise (milk at the door before 7 AM), points straight to the cause (route, rider, address, stock), and each failure costs both revenue and wasted milk. Pending and delivered counts follow it.

**7. Retention mechanic and abuse control.**

The delivery streak with milestone rewards at 7, 30 and 90 days. It rewards the daily habit and a prepaid, on-time wallet. A vacation pause keeps the streak, because a planned pause is a customer using the product properly, and resetting it would punish a customer who planned ahead. Abuse: each reward is given once (checked against earned badges), offers have a per-customer usage limit, and the first-week offer is only for a customer's first subscription. At scale I would add device and payment-method checks to catch many new accounts.

**8. What I cut, and what I would build next.**

See the next section.

## What I cut (honest list)

- **Server-side enforcement.** To finish in time, the business logic (cutoff, lockout, wallet debit, offer, streak) runs in the Flutter app against Firestore, and the Firestore rules are open for the demo. This does **not** meet the brief's requirement that the lockout and offers are calculated on the server. The Cloud Functions version is in `functions/` but is not deployed.
- **Razorpay.** Test checkout opens with the test key id. The order is **not** created on a backend and the payment signature is **not** verified server side; the app credits the wallet after Razorpay reports success (once per payment id). The Razorpay secret is not in the app.
- **Auth.** Mock OTP, not Firebase Auth.
- **Lockout.** The Delivered button is disabled after the lockout time and the app refuses it. Open stops are not automatically turned into "missed delivery window" by a server job.
- **Seed data.** Fewer than the brief asks for: the brief wants 20 customers, 2 riders with routes today and 7 days of history; this build has 6 demo customers, 3 riders and a manual Generate button.
- **Tests.** No automated unit tests are included.
- **Not built:** automatic nightly stop generation, push notifications, monthly statement, referral codes, levels, scratch cards.

**Next, with one more week:** deploy the Cloud Functions and move every action to them (server clock for cutoff and lockout, Razorpay order creation, signature verification and webhook), lock down Firestore rules, add a scheduled job that generates stops each night and marks the missed-window stops, add Firebase Auth with a real OTP, seed 20 customers and 7 days of history, and write unit tests for the cutoff, lockout, wallet and offers.

## AI tools used

AI assistance (Claude) was used for the screen layouts, Firestore action code, the home page redesign, the Cloud Functions draft and this README. I reviewed the code and tested the flows on a device.