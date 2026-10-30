# User Manual

## 1. Requirements
- Node.js 18 or newer
- Flutter SDK and Google Chrome

## 2. Start the system
1. Open a terminal in the project folder.
2. Copy the settings file: `copy .env.example .env`
3. Run `node server/server.js`.
4. You should see a line containing `"event":"server_started"`.
   ![Server started](screenshots/01-server-started.png)
5. In a second terminal, run `cd flutter_web` and then `flutter run -d chrome`. The app opens in Chrome.

## 3. Choose your role
Use the dropdown at the top right to pick **Student** or **Staff**. Staff also see the **Review queue** tab.
(This is a demo switch. Real login is added in Week 14.)

## 4. Create an appointment
1. Open the **New** tab.
2. Enter the student name and choose a service.
3. Click **Pick date and time** and choose a future time.
4. Click **Create appointment**.
5. Expected: a "Appointment created" message appears and the list opens.
   ![Create appointment](screenshots/02-create-appointment.png)

## 5. Read the reminder status
The **Appointments** tab shows each appointment's status:

| Status | Meaning |
|---|---|
| scheduled | waiting for the reminder time |
| retrying | the first send failed, trying again |
| reminded | reminder sent |
| needs_review | staff must handle it |
| resolved | staff handled it |
| expired | start time passed before a reminder was sent |
| cancelled | cancelled by the user |

Click the refresh button to update the list.
![Appointment list](screenshots/03-appointment-list.png)

## 6. Cancel an appointment
Appointments that are `scheduled` or `retrying` show a **Cancel** button. Click it to cancel.
![Cancel](screenshots/04-cancel.png)

## 7. Staff: handle the review queue
1. Switch the role to **Staff**.
2. Open the **Review queue** tab.
3. Contact the student by another channel (for example, a phone call).
4. Click **Resolve**, type a note about what you did, and confirm.
   ![Review queue](screenshots/05-review-queue.png)

## 8. Messages you may see
| Message | Meaning | What to do |
|---|---|---|
| Name is required. | the name field was empty | type a name |
| Please choose a service. | no service selected | pick one from the list |
| Choose a future date and time. | the time already passed | pick a later time |
| Please choose a role to continue. | no role was sent | choose Student or Staff |
| Staff access is required. | a student opened a staff page | switch to Staff |
| Cannot reach the server... | the backend is not running | start `node server/server.js` and press Try again |
| Cannot cancel an appointment that is ... | already reminded or expired | no action needed |