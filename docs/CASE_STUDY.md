# Case Study 128: Skillshare Creative Learning Platform

**Industry:** Skill Development  
**Programme:** B.Tech Computer Science Engineering and AI, 2024–28  
**Course:** Cross Platform Application Development — Flutter  
**Institution:** ITM Skills University  
**Semester:** V

## Problem and product approach

Indian creators need flexible creative education in design, photography, writing and marketing. Project practice, peer feedback and offline access help them build skills despite uneven connectivity and busy schedules.

The learner journey is discover → preview → learn → make → share → receive feedback. Discovery provides duration, syllabus, level, instructor credibility, testimonials and project examples. My learning collects progress and bookmarks. Downloads provide storage management; workshops add scheduled group practice; the teacher studio supports class planning and performance review.

## Pricing

| Plan | Price | Access |
|---|---|---|
| Monthly | ₹799/month | Unlimited classes |
| Annual | ₹4,999/year | Approximately 48% less than twelve monthly payments |
| Team | ₹2,999/month | Five members including the owner |
| Trial | Seven days | Full app access and remaining-day countdown |

Razorpay Test mode is wired for server-created orders, checkout, signature verification, captured-payment validation, receipts and fixed-period access. A real provider checkout still requires test API keys in `backend/.env`; no real Razorpay transaction has been run. Test mode does not move real money, and automatic recurring subscriptions are not implemented.

Discovery includes nine free courses and tutorial series from Canva Design School, The Open University’s OpenLearn, HubSpot Academy and Adobe Learn. Their official pages and available course outlines are linked in-app. Provider videos play on the official sites; the six original Skillshare-style sample courses use a short public Flutter sample clip.

## Technical implementation

Flutter Material 3, Inter and shared design tokens provide responsive screens. Desktop uses a sidebar; phone layouts use bottom navigation and a More menu.

AppStore is a ChangeNotifier provider backed by a Python FastAPI REST API. SQLAlchemy models and Alembic migrations persist accounts, enrolments, chapter completion, bookmarks, projects, feedback, bookings, trial timestamps, payment orders, team seats and teacher courses. Argon2 passwords and hashed bearer sessions protect accounts. Flutter Secure Storage holds the client session; SharedPreferencesAsync caches display state and local download metadata.

VideoPlayer handles playback, seeking and speed. Streamed HTTP downloads expose progress and enforce storage limits. Conditional imports select native file storage or web Cache Storage. Web playback uses a temporary Blob URL released on player disposal.

Forms validate project text, image decoding, upload sizes and email addresses. The app prevents duplicate members, more than five seats and restarting an expired trial, and reports storage/download failures.

## Production extension

Accounts, shared community data, server-verified payment flow and actual enrolment/project/chapter analytics are implemented. A public launch still needs email verification/recovery, video hosting/transcoding, object storage, moderation, HTTPS deployment, live conferencing, recurring billing and refund administration. SQLite is the local SQL database; PostgreSQL configuration is included. Offline playback covers media hosted for this app; external course providers control their own offline options. New learning activity needs a server connection.

## Presentation

Follow the README demonstration to show each requirement. Explain the remaining service boundaries and distinguish the illustrative syllabus duration from the real short sample used for playback.
