# Backup, restore and recovery

What to do before a test install, and how to get the watch back if something goes wrong. None of this touches the sensor: the phone app keeps its own slot, so there is no need to stop or replace the sensor.

## Before installing

1. Sync the watch with Garmin Connect.
2. Back up from the watch. On the fēnix 7: hold **MENU** > System > Back Up & Restore > Back Up Now (and turn on automatic backups). The vívoactive 5 manual does not list this item.
3. Also copy the watch's `GARMIN` folder to a dated folder on the computer; maps and music can be skipped. Check the date of `GARMIN/Backup/Backups/settings_backup.bak`: that is the day you can go back to. The copy holds personal data, so do not publish it or attach it to an issue.
4. Install one new thing at a time, never an app and a watch face together.

## If something goes wrong, lightest remedy first

1. **The app stops finding the sensor.** Restart the watch, open the app and leave it open until the first reading. fēnix 7: hold **LIGHT** until it turns off, then hold it again. vívoactive 5: hold the button shown in the manual for 15 seconds, then for one second to turn it on.
2. **You want the app gone.** See [Removing everything](#removing-everything).
3. **The watch keeps restarting.** Power it off, connect it to the computer and remove the last thing installed. If the computer cannot see it, only a full reset is left, and that **erases everything**. From the menu on the fēnix 7: MENU > System > Reset > Delete Data and Reset Settings. If the menu cannot be reached, a Garmin forum thread describes this for the fēnix 7: with the watch off, hold **START** and **BACK**, press **LIGHT**, release START at the first beep and BACK at the second. If that fails, contact Garmin support.
4. **Restore the backup from the phone** (Garmin manual, fēnix 7): Garmin Connect > Garmin Devices > your watch > System > Back Up & Restore > Device Backups > pick a date > Restore from Backup > Restore, then confirm on the watch.
5. **Restore the backup from the computer** (not in the manual; worked once, on a fēnix 7 with firmware 28.08). Use only a copy made from the same watch and firmware version. Copy `settings_backup.bak` and, if present, `content_backup_0.bak` from your saved `GARMIN/Backup/Backups` to `GARMIN/Backup/Restore` on the watch, unplug it, then confirm under System > Back Up & Restore. Untested on every other model.
6. **Afterwards**, sideloaded apps have to be installed again and the sensor paired again with its four-digit code. Do not reinstall the build that caused the restarts.

## Removing everything

1. If a watch face that shows the glucose is in use, choose another one first. If you also added a data field that shows it, take it off the activity screens.
2. Connect the watch to the computer and open Garmin Express. In the list of installed Connect IQ apps, remove the watch face, then the app. This worked on one fēnix 7, also for a program copied over USB. Such a program may no longer be visible in `GARMIN/APPS` although it is still installed.
3. If it is not in the list, try the **Connect IQ Store** app on the watch, under the installed apps. On some models users report that sideloaded programs [cannot be removed from the phone](https://forums.garmin.com/apps-software/mobile-apps-web/f/connect-iq-store-android/367795/bug-regression-can-t-delete-side-loaded-apps-from-connect-iq/1763853).
4. Restart the watch and check that the programs are gone.

The sensor keeps working with the phone and does not have to be stopped or replaced. Recorded activities stay. There is no need to restore the backup: do it only if you also want the old settings back. A full reset removes everything, but it is the last resort.

Sources: Garmin manuals for the [fēnix 7](https://www8.garmin.com/manuals/webhelp/GUID-C001C335-A8EC-4A41-AB0E-BAC434259F92/EN-US/GUID-EE48B393-454D-4F32-B8B0-F598F2E8CB0A.html) and [vívoactive 5](https://www8.garmin.com/manuals-apac/webhelp/vivoactive5/EN-SG/GUID-AD98BC56-8263-4903-B0C2-ECBB9EE040B2-6788.html), a [Garmin forum thread](https://forums.garmin.com/outdoor-recreation/outdoor-recreation/f/fenix-7-series/397955/stuck-in-reset-to-default-loop-after-the-latest-update-13-december-2024-with-software-19-34) for the button reset, and experience with a single fēnix 7 for the rest.
