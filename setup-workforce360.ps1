
$ErrorActionPreference = "Stop"

$Project = "C:\Users\nidar\OneDrive\Desktop\kanavu(day3)"

Write-Host "`n======================================" -ForegroundColor Magenta
Write-Host "       WORKFORCE 360 SETUP" -ForegroundColor Magenta
Write-Host "======================================`n" -ForegroundColor Magenta

# 1. Verify project folder
if (!(Test-Path -LiteralPath $Project)) {
    New-Item -ItemType Directory -Path $Project -Force | Out-Null
}

Set-Location -LiteralPath $Project

$Existing = Get-ChildItem -Force
if ($Existing.Count -gt 0) {
    Write-Host "Folder is not empty. Setup stopped to protect existing files." -ForegroundColor Red
    exit 1
}

# 2. Create React frontend
Write-Host "`n[1/7] Creating React + Vite frontend..." -ForegroundColor Cyan

npm create vite@latest frontend -- --template react

if ($LASTEXITCODE -ne 0) { throw "Frontend creation failed." }

Set-Location "$Project\frontend"

# 3. Install frontend packages
Write-Host "`n[2/7] Installing frontend packages..." -ForegroundColor Cyan

npm install

if ($LASTEXITCODE -ne 0) { throw "Frontend installation failed." }

npm install react-router-dom axios lucide-react recharts

if ($LASTEXITCODE -ne 0) { throw "Frontend dependency installation failed." }

# 4. Create frontend architecture
Write-Host "`n[3/7] Creating frontend architecture..." -ForegroundColor Cyan

$FrontendFolders = @(
    "src\assets",
    "src\components\common",
    "src\components\forms",
    "src\components\layout",
    "src\components\dashboard",
    "src\pages\public",
    "src\pages\hr",
    "src\pages\employee",
    "src\pages\auth",
    "src\layouts",
    "src\routes",
    "src\context",
    "src\hooks",
    "src\services",
    "src\services\api",
    "src\utils",
    "src\styles",
    "src\data"
)

foreach ($Folder in $FrontendFolders) {
    New-Item -ItemType Directory -Path $Folder -Force | Out-Null
}

# Vite API proxy
@'
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

export default defineConfig({
  plugins: [react()],
  server: {
    port: 3000,
    proxy: {
      "/api": {
        target: "http://localhost:5000",
        changeOrigin: true
      }
    }
  }
});
'@ | Set-Content "vite.config.js"

# 5. Create backend architecture
Write-Host "`n[4/7] Creating Express backend..." -ForegroundColor Cyan

Set-Location $Project

$BackendFolders = @(
    "backend\src\config",
    "backend\src\routes",
    "backend\src\controllers",
    "backend\src\services",
    "backend\src\models",
    "backend\src\middleware",
    "backend\src\validators",
    "backend\src\utils",
    "backend\src\constants",
    "backend\src\jobs",
    "backend\src\templates",
    "backend\tests"
)

foreach ($Folder in $BackendFolders) {
    New-Item -ItemType Directory -Path $Folder -Force | Out-Null
}

# Backend package
@'
{
  "name": "workforce360-backend",
  "version": "1.0.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "nodemon src/server.js",
    "start": "node src/server.js"
  }
}
'@ | Set-Content "backend\package.json"

Set-Location "$Project\backend"

npm install express mongoose dotenv cors helmet express-rate-limit cookie-parser express-session connect-mongo bcryptjs zod

if ($LASTEXITCODE -ne 0) { throw "Backend installation failed." }

npm install -D nodemon

if ($LASTEXITCODE -ne 0) { throw "Nodemon installation failed." }

# 6. Generate backend starter files
Write-Host "`n[5/7] Creating backend starter files..." -ForegroundColor Cyan

@'
import express from "express";
import cors from "cors";
import helmet from "helmet";
import rateLimit from "express-rate-limit";
import cookieParser from "cookie-parser";
import dotenv from "dotenv";

dotenv.config();

const app = express();

app.use(helmet());
app.use(cors({
  origin: process.env.CLIENT_URL || "http://localhost:3000",
  credentials: true
}));
app.use(express.json({ limit: "1mb" }));
app.use(cookieParser());

app.use(rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 200
}));

app.get("/api/v1/health", (req, res) => {
  res.json({
    success: true,
    message: "WORKFORCE 360 API is running",
    data: { status: "healthy" }
  });
});

export default app;
'@ | Set-Content "src\app.js"

@'
import mongoose from "mongoose";
import app from "./app.js";
import dotenv from "dotenv";

dotenv.config();

const PORT = process.env.PORT || 5000;

async function startServer() {
  try {
    if (process.env.MONGO_URI) {
      await mongoose.connect(process.env.MONGO_URI);
      console.log("MongoDB connected successfully");
    } else {
      console.log("MongoDB not configured yet. API runs without database.");
    }

    app.listen(PORT, () => {
      console.log(`WORKFORCE 360 API: http://localhost:${PORT}`);
    });
  } catch (error) {
    console.error("Server startup failed:", error.message);
    process.exit(1);
  }
}

startServer();
'@ | Set-Content "src\server.js"

@'
PORT=5000
CLIENT_URL=http://localhost:3000
MONGO_URI=
SESSION_SECRET=replace_with_a_long_random_secret
NODE_ENV=development
'@ | Set-Content ".env.example"

@'
node_modules/
.env
dist/
coverage/
*.log
.DS_Store
'@ | Set-Content ".gitignore"

# 7. Root scripts and documentation
Write-Host "`n[6/7] Configuring project startup..." -ForegroundColor Cyan

Set-Location $Project

@'
{
  "name": "workforce360",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "dev": "concurrently -k -n FRONTEND,BACKEND \"npm run dev --prefix frontend\" \"npm run dev --prefix backend\"",
    "frontend": "npm run dev --prefix frontend",
    "backend": "npm run dev --prefix backend"
  }
}
'@ | Set-Content "package.json"

npm install -D concurrently

if ($LASTEXITCODE -ne 0) { throw "Root dependency installation failed." }

@'
# WORKFORCE 360

Full-stack Human Resource Management System.

## Technology
- React + Vite
- Node.js + Express
- MongoDB + Mongoose

## Project structure
- frontend: React application
- backend: Express API
- backend/src: server architecture

## Start development
Run `npm run dev` from the project root.

Frontend: http://localhost:3000
Backend health: http://localhost:5000/api/v1/health

## Environment
Copy `backend/.env.example` to `backend/.env`.
Configure MongoDB before using database features.

## Security
Never commit `.env` files or production secrets.
'@ | Set-Content "README.md"

Copy-Item "backend\.env.example" "backend\.env"

# 8. Finish
Write-Host "`n[7/7] Setup completed!" -ForegroundColor Green

Write-Host "`nProject location:" -ForegroundColor Yellow
Write-Host $Project

Write-Host "`nStart both applications using:" -ForegroundColor Yellow
Write-Host "cd `"$Project`""
Write-Host "npm run dev"

Write-Host "`nFrontend: http://localhost:3000" -ForegroundColor Green
Write-Host "Backend:  http://localhost:5000/api/v1/health" -ForegroundColor Green

Write-Host "`nWORKFORCE 360 foundation created successfully!" -ForegroundColor Magenta
