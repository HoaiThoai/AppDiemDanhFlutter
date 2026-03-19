# LTTBDD Project

This repository contains the source code for the LTTBDD project, which is divided into two main components: a backend application and a frontend mobile application.

## 📂 Project Structure

- `Backend_API/`: Contains the backend API source code, developed using **Visual Studio 2022**.
- `Frontend/`: Contains the mobile application source code, developed with **Flutter** using **Android Studio**.

## 🚀 Getting Started

### Backend (Visual Studio 2022)

1. Open the solution file (`.sln`) inside the `Backend_API` folder using Visual Studio 2022.
2. Restore the NuGet packages if they are not restored automatically.
3. Configure your database connection strings in the `appsettings.json` file (if applicable).
4. Build and run the project (Press `F5` or `Ctrl+F5`).

### Frontend (Flutter)

1. Open the `Frontend` folder in Android Studio.
2. Ensure you have the Flutter SDK installed and configured.
3. Open a terminal in the `Frontend` directory and install the dependencies:
   ```bash
   flutter pub get
   ```
4. Configure the API endpoint in your Flutter code to point to your running backend (e.g., `http://localhost:<port>` for local testing, or your deployed backend URL).
5. Select an emulator or physical device and click the Run button (or use `flutter run`).

## 🛠️ Prerequisites

- **Backend**: Visual Studio 2022, .NET SDK.
- **Frontend**: Android Studio, Flutter SDK, Dart SDK.
