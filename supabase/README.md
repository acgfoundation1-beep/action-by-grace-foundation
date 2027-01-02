# School of Ambassadors cohort forum backend

This repository's website is hosted as static GitHub Pages. Secure student sign-in, private cohort membership, question storage, moderation and live messaging require a backend.

## Chosen starter: Supabase
The free tier currently includes Auth, a Postgres database and Realtime. Important free-tier limits: projects may pause after one week of inactivity; the free database has 500 MB and no automatic backups. Check current pricing before launch: https://supabase.com/pricing

## Setup required before connecting the website
1. Create a Supabase account and a new project: https://supabase.com/dashboard
2. In the Supabase SQL Editor, run `schema.sql` from this folder.
3. In Database > Publications, enable Realtime for `forum_messages`.
4. In Project Settings / Connect, copy the Project URL and the publishable key (or legacy anon key).
5. Send only the Project URL and publishable key to the website developer for frontend configuration. These are intended for browser use when Row Level Security is correctly configured.
6. Never share or paste the secret key or service_role key. Never put either in GitHub or browser code.

## Access model
- Students only see cohorts to which an administrator has added them as active members.
- Students submit questions; questions remain private to their author, assigned lecturer and administrators until approved.
- Active cohort members can read cohort messages.
- Only active cohort members, the assigned lecturer for that day, or an administrator can post in the relevant room.
- Administrators manage cohorts, membership, course-day timetable and lecturer assignment.
- Admin and lecturer privileges must be assigned through trusted app_metadata, not user-editable profile metadata.

## Seven-day cohort timetable
1. Purpose — Kingdom Identity and Life Assignment Discovery
2. Effective Christianity
3. Productive Christianity
4. Leadership and Influence
5. Excellence
6. Financial Management — Financial Wisdom
7. Relationship and Marriage

## Important
This is the database foundation, not a deployed student portal. The website must still be connected to this project, administrator onboarding must be secured, and the policies must be tested with student, lecturer and admin test accounts before real student data is collected. The current email-based question form remains in place until that integration is completed.
