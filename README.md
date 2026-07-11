# AI Powered Diabetes Self Management System

A comprehensive Flutter-based healthcare application designed to help diabetic patients monitor, manage, and improve their health using AI-powered assistance.

The system combines artificial intelligence, health tracking, personalized meal recommendations, and chatbot-based support to provide users with a smarter approach to diabetes self-management.

---

# Developed By

## Zynox Tech

Website: https://zynoxtech.site  
Email: hello@zynoxtech.site  
Location: Abbottabad, Pakistan

Zynox Tech is a software development company specializing in:

- Artificial Intelligence Solutions
- Mobile Application Development
- Web Application Development
- Healthcare Software Solutions
- Enterprise Software Systems
- Custom Digital Products

We build secure, scalable, and innovative technology solutions that help businesses and organizations solve real-world problems.

For software development services and technology partnerships:

Website: https://zynoxtech.site  
Email: hello@zynoxtech.site

---

# Project Overview

AI Powered Diabetes Self Management System is a healthcare-focused mobile application built using Flutter and Firebase.

The application helps diabetic patients:

- Track glucose readings
- Analyze food nutrition
- Receive personalized meal plans
- Monitor health progress
- Interact with an AI assistant

The goal of this system is to provide users with an intelligent digital health companion for better diabetes management.

---

# Features

## User Authentication

Secure account management using Firebase Authentication.

Features:

- User registration
- Secure login
- Profile management
- Personal health information storage

Users can maintain:

- Age
- Gender
- Weight
- Health history
- Diabetes-related information

---

# Health Dashboard

After login, users get access to a personalized dashboard including:

- Recent glucose readings
- Food analysis history
- Meal plan summaries
- Quick access to AI tools
- Health tracking overview

---

# AI Food Analysis

The application provides AI-powered food analysis through image processing.

Users can:

- Upload food images from camera or gallery
- Add food preparation details
- Analyze nutritional information

The system provides:

- Estimated calorie information
- Glucose impact prediction
- Personalized recommendations

---

# Personalized Meal Planning

The application generates diabetic-friendly meal recommendations based on:

- User age
- Gender
- Weight
- Previous glucose readings
- Health history
- User preferences

---

# AI Chatbot Assistant

The built-in AI assistant helps users with:

- Diabetes-related questions
- Meal suggestions
- Health tracking guidance
- Food analysis requests
- General diabetes management information

---

# Health Reports

Users can monitor their progress through:

- Glucose history
- Food analysis records
- Meal plan tracking
- Health trends and insights

---

# Technology Stack

## Mobile Application

- Flutter
- Dart

## Backend Services

- Firebase Authentication
- Firebase Firestore
- Firebase Storage

## State Management

- Provider

## Local Storage

- SharedPreferences

## UI Design

- Material Design
- Custom White & Blue Theme

## Image Processing

- Image Picker

---

# Getting Started

## Requirements

Before running this project, install:

- Flutter SDK 3.9+
- Dart SDK
- Android Studio or VS Code
- Firebase Account

Check Flutter setup:

```bash
flutter doctor
```

---

# Installation

Clone the repository:

```bash
git clone https://github.com/yourusername/AI-Diabetes-Mgt-System.git
```

Navigate into the project:

```bash
cd AI-Diabetes-Mgt-System
```

Install dependencies:

```bash
flutter pub get
```

---

# Firebase Configuration

Create a Firebase project:

```
https://console.firebase.google.com
```

Enable:

- Firebase Authentication
- Email/Password Login
- Firestore Database
- Firebase Storage

Update:

```
lib/firebase_options.dart
```

with your Firebase configuration.

---

# Run Application

Start the application:

```bash
flutter run
```

The application will run on:

- Android Emulator
- Physical Android Device

---

# Firestore Database Structure

## Users Collection

```
users/{userId}

{
 fullName,
 email,
 age,
 gender,
 weight,
 healthHistory,
 isProfileComplete,
 createdAt,
 updatedAt
}
```

---

## Sugar Readings

```
sugar_readings/{readingId}

{
 reading,
 dateTime,
 userId
}
```

---

## Food Analysis Reports

```
calorie_reports/{reportId}

{
 foodName,
 calories,
 glucoseImpact,
 imageUrl,
 description,
 dateTime,
 userId
}
```

---

## Meal Plans

```
meal_plans/{planId}

{
 mealPlan,
 generatedAt,
 userId,
 userAge,
 userWeight,
 userGender,
 recentReadings
}
```

---

# Application Architecture

```
lib/

├── main.dart

├── firebase_options.dart

├── services/

│   ├── auth_service.dart

│   └── user_service.dart


├── screens/

│   ├── auth/

│   │   ├── login_screen.dart

│   │   └── register_screen.dart


│   ├── dashboard/

│   │   └── dashboard_screen.dart


│   ├── profile/

│   │   └── profile_screen.dart


│   ├── food/

│   │   └── food_scanner_screen.dart


│   ├── chatbot/

│   │   └── chatbot_screen.dart


│   └── reports/

│       └── reports_screen.dart
```

---

# Design Theme

The application uses a clean healthcare-focused interface.

Colors:

| Element | Color |
|---|---|
| Primary Blue | #2196F3 |
| Secondary Blue | #1976D2 |
| Background | #FFFFFF |
| Surface | #F5F5F5 |

---

# Usage Workflow

## Getting Started

1. Register an account
2. Complete health profile
3. Add glucose readings
4. Scan food items
5. Generate personalized meal plans
6. Use AI chatbot assistance
7. Monitor health reports

---

# Food Analysis Workflow

1. Open food scanner
2. Capture or upload food image
3. Add preparation details
4. Receive AI analysis
5. Save results for future tracking

---

# Security & Privacy

The application follows secure data handling practices:

- Firebase Authentication security
- Protected user profiles
- Secure cloud storage
- Controlled access to health information

Note: This application is designed as a health management assistant and does not replace professional medical advice.

---

# Future Enhancements

Planned improvements:

- Wearable device integration
- Advanced AI food recognition
- Doctor dashboard
- Medication reminders
- Health API integration
- Offline support
- Smart glucose prediction models

---

# License

This project is licensed under the MIT License.

---

# About Zynox Tech

Zynox Tech creates modern software solutions for businesses, startups, and organizations.

Our services include:

- AI Development
- Mobile Applications
- Web Platforms
- Enterprise Software
- Healthcare Technology
- Business Automation

Website:

https://zynoxtech.site

Email:

hello@zynoxtech.site

Location:

Abbottabad, Pakistan

---

Developed by **Zynox Tech**
