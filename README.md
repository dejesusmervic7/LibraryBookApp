# BookVault — Book Library App

A production-oriented Flutter Book Library application designed using Clean Architecture, Riverpod, Material 3, local preferences, local notifications for reading reminders, input validation, sanitization, and a Supabase PostgreSQL backend.

The app features a modern, premium user interface with **Light and Dark Mode**, elegant card layouts, smooth animations, and a clean reading-focused design that allows users to organize and manage their personal book collection.

---

# Supabase Database Setup

BookVault integrates directly with Supabase. The database setup includes tables for user `profiles` and `books` with strict Row-Level Security (RLS) policies to ensure users can only access their own library.

## Project Details

- **Project URL**: `https://YOUR_PROJECT.supabase.co`
- **Publishable Key**: `YOUR_SUPABASE_ANON_KEY`

## Applying Migrations

Apply the database migrations located in `supabase/migrations/` to create the required database schema.

Using the Supabase CLI:

```bash
supabase login
supabase init
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

> **Note:** The migrations will create the required `profiles` and `books` tables, enable Row-Level Security (RLS), configure security policies, and prepare the database for authentication and book management.

---

# Features

## Authentication

- User Registration
- User Login
- Secure Logout
- Persistent User Sessions

## Book Management (CRUD)

- Add Books
- Edit Book Information
- Delete Books
- View Book Details

## Reading Management

- Organize books by reading status
  - 📚 Want to Read
  - 📖 Currently Reading
  - ✅ Finished Reading
- Search books by title, author, or genre
- Rate books (1–5 Stars)
- Upload custom book cover images

## User Profile

- View Profile Information
- Reading Statistics
- Logout

## Settings

- Light & Dark Mode
- Notification Preferences

## Notifications

- Daily Reading Reminders
- Custom Reading Reminder Time
- Local Notifications

---

# Getting Started

## Install Dependencies

```bash
flutter pub get
```

## Run the Application

Run on Microsoft Edge:

```bash
flutter run -d edge
```

Run on Windows Desktop:

```bash
flutter run -d windows
```

Run on your default connected device:

```bash
flutter run
```

---

# Troubleshooting

If you encounter dependency or build cache issues:

```bash
flutter clean
flutter pub get
flutter run
```

---

# Testing & Quality

Run unit tests:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

Format the project:

```bash
dart format .
```

---

# Project Architecture

The application follows **Clean Architecture** principles to maintain scalability, maintainability, and separation of concerns.

```
lib/
├── core/
├── features/
│   ├── authentication/
│   ├── books/
│   ├── profile/
│   ├── notifications/
│   └── settings/
├── shared/
└── main.dart
```

---

# Tech Stack

- **Framework:** Flutter
- **Language:** Dart
- **Backend:** Supabase
- **Database:** PostgreSQL (Supabase)
- **Authentication:** Supabase Auth
- **Storage:** Supabase Storage
- **State Management:** Riverpod
- **UI:** Material 3
- **Notifications:** Flutter Local Notifications

---

# License

This project was developed as an academic Flutter mobile application demonstrating authentication, CRUD operations, cloud database integration, local notifications, dark mode support, and Clean Architecture using Supabase.# LibraryBookApp
