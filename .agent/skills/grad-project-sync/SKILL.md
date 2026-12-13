---
name: grad-project-sync
description: Monitors the AI and Web GitHub repos, inspects the Swagger OpenAPI spec and Figma Web/Mobile tabs, reports changes, proposes a Flutter implementation plan, and applies approved changes locally.
---

# Graduation Project Sync & Flutter Implementation Workflow

## Project Sources
- **AI Repo (Monitor & Explain only):** `https://github.com/saraashraf29/Graduation-Project-AI`
- **Data Science Repo (Monitor & Explain only):** `https://github.com/SousanaHany/DataScience_GraduationProject`
- **Web Repo (Frontend/Integration):** `https://github.com/Ahmedhossam447/Graduation-project-frontend`
- **Swagger / OpenAPI:** `http://130.110.99.157:8080/swagger/index.html` (prefer fetching the raw JSON spec at `http://130.110.99.157:8080/swagger/v1/swagger.json` or discovering the spec URL from the Swagger page).
- **Figma (via Figma MCP):**
  - `Web` tab/page: source of new screens, layouts, and user flows.
  - `Mobile` tab/page: reference for existing mobile design system, components, and theme.
- **State File:** `.agents/sync_state.json` (create if missing) storing:
  ```json
  {
    "last_ai_commit": "",
    "last_data_commit": "",
    "last_web_commit": "",
    "last_checked_at": ""
  }
  ```

---

## Step 1: Gather Updates (Read-Only)
1. **Check State:** Read `.agents/sync_state.json` if it exists.
2. **AI Repo Analysis:**
   - Fetch recent commits and diffs since `last_ai_commit` (using `gh api` or `git` in a temp/read-only check; if no previous commit is saved, inspect the latest 5 commits).
   - Explain clearly: what files/features were added or modified, what they do, and how they affect the overall system.
3. **Data Science Repo Analysis:**
   - Fetch recent commits and diffs since `last_data_commit` (using `gh api` or `git` in a temp/read-only check; if no previous commit is saved, inspect the latest 5 commits).
   - Explain clearly: what files, datasets, notebooks, pipelines, or features were added or modified, what they do, and how they affect the overall system.
4. **Web Repo Analysis:**
   - Fetch recent commits and diffs since `last_web_commit` (or latest 5 commits on first run).
   - Identify new features, UI flows, API calls, and business logic changes that should be mirrored in the Flutter app.
5. **Swagger / OpenAPI Inspection:**
   - Fetch the OpenAPI JSON spec (`curl -s http://130.110.99.157:8080/swagger/v1/swagger.json` or check `/swagger/index.html` for the exact JSON path).
   - Extract relevant new or updated endpoints, HTTP methods, auth headers, request payloads, and response schemas.
6. **Figma Inspection (via Figma MCP):**
   - Ask the user for the Figma file link/node if not already known in the conversation.
   - Read the `Web` tab/page for any new screens or UI changes, and check the `Mobile` tab/page for matching mobile styles, colors, typography, and reusable components.
   - *(Note: Figma MCP is read-only; translate `Web` designs directly into Flutter UI following the `Mobile` design system.)*
7. **Inspect Local Flutter Project:**
   - Check `pubspec.yaml`, folder structure, state management (Bloc/Cubit, Riverpod, Provider, GetX, etc.), networking layer (Dio/http), and existing models/screens so the plan matches the codebase conventions.

---

## Step 2: Report & Propose Plan (STOP AND WAIT FOR APPROVAL)
Present a structured summary in Arabic/English with:
1. **تقرير الـ AI Repo:** إيه اللي زاد/اتعدل ومعناه إيه.
2. **تقرير الـ Data Repo:** إيه اللي زاد/اتعدل في شغل الداتا ومعناه إيه.
3. **تقرير الـ Web + Swagger + Figma:** إيه الميزات أو الـ Endpoints أو الشاشات الجديدة.
4. **خطة التنفيذ على Flutter (Implementation Plan):**
   - الـ Models / DTOs المطلوبة (بناءً على Swagger).
   - الـ API Services / Repositories.
   - الـ State Management & Logic.
   - الـ UI Screens / Widgets (بناءً على Figma + ستايل المشروع).
   - قائمة الملفات اللي هتتعدل أو تتضاف.

**CRITICAL RULE:** Do NOT edit any Flutter code files yet. Ask the user to approve or adjust the plan first.

---

## Step 3: Implement & Verify (Only After User Approval)
1. Apply the approved changes to the local Flutter project following existing architecture and code style.
2. Run `flutter pub get` (if dependencies changed) and `flutter analyze` (plus relevant tests if present) to verify zero errors.
3. Update `.agents/sync_state.json` with the latest commit SHAs from all monitored repos (`last_ai_commit`, `last_data_commit`, `last_web_commit`) and the current timestamp.~