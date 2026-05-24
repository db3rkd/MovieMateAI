# 🍿 MovieMate AI

MovieMate AI is your intelligent companion for discovering movies and TV shows. Stop endlessly scrolling through categories—just describe the "vibe" or mood you're looking for, and let Artificial Intelligence find the perfect match!

## ✨ Features

*   **🤖 AI-Powered Vibe Search:** Describe your mood (e.g., "A cyberpunk story with a sad ending" or "80s horror set in space"), and our Hugging Face vector AI will find the exact movies/shows that match.
*   **📅 Upcoming Releases & Notifications:** Keep track of movies and TV episodes that haven't aired yet. Set a reminder, and get a push notification on your device on the exact release day!
*   **📚 Personal Library:** Save your favorite titles to your watchlist and mark them as watched.
*   **🌍 Multi-Language Support:** The UI and AI search both support 11+ languages seamlessly!
*   **⚡ Modern UI:** Built with Flutter, featuring a beautiful glassmorphic design and smooth micro-animations.

## 🚀 Download & Install

You can download the latest Android APK directly from the Releases page:

**👉 [Download the latest APK here](https://github.com/db3rkd/MovieMateAI/releases/latest)**

*To install on Android, simply download the `.apk` file and tap on it. You may need to allow installation from "Unknown Sources" in your device settings.*

## 🛠️ Tech Stack

*   **Frontend:** [Flutter](https://flutter.dev/) & Dart
*   **Backend & Auth:** [Supabase](https://supabase.com/)
*   **Database:** PostgreSQL (with `pgvector` for AI semantic search)
*   **AI Model:** BAAI/bge-small-en-v1.5 via [Hugging Face](https://huggingface.co/)
*   **Data Source:** [TMDB API](https://www.themoviedb.org/)

## 🔒 Security Note

All sensitive keys (like Supabase API keys and Hugging Face tokens) are securely handled. Backend AI requests are routed through **Supabase Edge Functions**, keeping the frontend fully secure. 
