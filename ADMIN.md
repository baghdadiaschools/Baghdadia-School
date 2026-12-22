# School operating guide · دليل الإدارة

## Dashboard navigation

Select the menu icon for all tools, including School setup. Select the bell for notifications, monthly schedule status and recent activity. Teachers can also find their assignments and administration notices there. On touchscreens swipe inward from the corresponding edge. The menu opens on the left in English and on the right in Arabic. Select the floating Settings pill or the Settings entry above Logout in the menu. The sheet includes language and appearance. Select Follow system to restore automatic appearance. Close the sheet with the × button or swipe the handle down to return to your work.

تفتح أيقونة القائمة أدوات المدرسة، بما فيها إعداد المدرسة. اضغط على الجرس لعرض التنبيهات وحالة الجداول والنشاط الأخير. يجد المدرّس هنا أيضاً الشعب والمواد المكلّف بها وإعلانات الإدارة. اسحب من حافة الشاشة نحو الداخل لفتح اللوحة. تظهر القائمة على اليمين بالعربية وعلى اليسار بالإنجليزية. اضغط على زر الإعدادات العائم في أسفل الشاشة أو اختر الإعدادات من القائمة فوق تسجيل الخروج. يمكنك تغيير اللغة والمظهر أو اختيار مظهر النظام. للعودة إلى عملك اضغط على × أو اسحب المقبض إلى الأسفل.

## First login and organization

1. Sign in using the bootstrap code. In الإعدادات / Settings choose English or العربية. Settings also control appearance, sound, volume, motion, haptics and in-app indicators.
2. Under إدارة المدرسة / School management add academic years, classes, subjects and terms. Each term belongs to a year. Each section belongs to a year and class. Tap an item to edit. Create new sections for a new academic year to preserve history.
3. Open التقويم / Calendar. Friday and Saturday are non-school days unless overridden. Pick a date and name, then enable School day for a special opening or leave it off for a holiday. Save. Remove an override to restore the weekly default.

## Accounts and QR credentials

Use إدارة الحسابات / Manage accounts and Add. Enter a name, unique school ID including any leading zeros, role and student section. Leave the code blank for secure generation. Custom codes require 16–64 characters, both Latin letters and digits, with hyphens and underscores permitted.

After saving, use PNG to download the credential card while visible. Hand it to the correct person privately. A photograph of the QR is a copy of the code. Do not send it to a class group. If the card is lost or its display closed, choose Replace code and QR. Existing codes cannot be viewed.

For teachers open توزيع المدرسين / Teacher assignments under School management. Add one teacher, section and subject per assignment. Repeat for additional duties. The assignment controls student contacts, attendance, grades and homework. Keep at least two trusted active administrators on separate devices for recovery.

Search by name or ID and filter by role or status. Expand an account for actions.

- Students, teachers and administrators can use the same code or QR on unlimited devices. Signed-in devices counts unexpired sessions, including browser profiles. Logout affects only the current device.
- **Sign out all devices** ends all sessions. The current code still works. If a phone or card is lost, use **Replace code and QR** to end all sessions and invalidate the old code.
- Editing an account ends existing sessions. Disabling also blocks login until reactivation.
- Delete requires confirmation, permanently blocks login and preserves historical records. The last active administrator is protected.

يمكن للطالب والمدرّس والمدير تسجيل الدخول بالرمز نفسه على أي عدد من الأجهزة. تسجيل الخروج يخصّ الجهاز الحالي فقط. لإنهاء كل الجلسات اختر **تسجيل الخروج من جميع الأجهزة**. يبقى الرمز صالحاً. إذا فُقد الهاتف أو الرمز، اختر **إعادة إصدار الرمز وQR** لإنهاء الجلسات وإبطال الرمز القديم.

## Publish a monthly schedule

Open رفع الجدول الشهري / Upload monthly schedule. Add a month or open one to correct it. Choose academic year, class and section. For manual entry expand Add or correct a lesson. Select date, slot, subject and optional teacher. Enter times as HH:mm. Apply to draft replaces that date and slot. Delete a CSV row to clear a lesson.

Alternatively download the template and import UTF-8 CSV. Keep IDs as text. Use exact subject names and an assigned teacher's school ID. The last three fields can be empty. Example rows assume those subjects and IDs exist.

```csv
date,lesson,subject,teacher_id,start,end
2026-12-13,1,الرياضيات,00042,08:00,08:45
2026-12-13,2,English,,,
```

Review the preview and correct any row numbers reported. Slots must be 1 through 7, unique per day and inside the selected month. Publication replaces the entire selected month for this section. PDF and image references are for reading only. Check the displayed date and calendar exceptions on the student screen. The schedule shows today before noon and tomorrow from noon onward, using Baghdad time.

## Teaching, communication and attendance

- Teachers use Manage grades to select an assigned section, subject, student and term. Enter an assessment name, date, score and maximum. Tap an existing grade to revise it. Changes record editor, time and previous values.
- Send homework targets a section and subject. Students can mark personal completion without submitting work. Expanding a publication marks it read. Use edit or withdraw for your own posts. Administrators can moderate announcements.
- Whole school includes all active roles. Teachers only is restricted to staff and administrators. Use messages to start a direct conversation. Students and teachers can reply to administrators who have contacted them.
- Teachers open Record attendance, select a section and day, then tap each student to set a status. Administrators use Attendance history. Choose one section, one date and all statuses for the unrecorded roster. Tap an existing record to correct it. A missing entry does not count as absent.
- Use a date range up to one year, section, student and status filters for totals and CSV export. Exports contain recorded entries, editor and timestamp. Import the school_id column as text in spreadsheet software to preserve zeros.
- Refresh after changes. If the network failed during a save, inspect the latest data before trying again. Delete private downloads from shared devices when finished.
