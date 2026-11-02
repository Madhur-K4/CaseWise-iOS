# CaseWise 📚

**Learn law. Understand cases. Think critically.**

CaseWise is an iOS application designed to make legal education more accessible, structured, and engaging through case-based learning. Initially focused on Criminal Law, the app aims to help law students understand important legal cases, explore legal concepts, and track their learning progress through a clean, book-inspired interface.

The project is currently in the **MVP development stage**. The initial focus is on building and refining the SwiftUI frontend, followed by integrating Supabase for authentication, database management, and persistent user progress.

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Problem Statement](#problem-statement)
3. [Project Goals](#project-goals)
4. [Key Features](#key-features)
5. [Application Structure](#application-structure)
6. [Technology Stack](#technology-stack)
7. [System Architecture](#system-architecture)
8. [Development Roadmap](#development-roadmap)
9. [Getting Started](#getting-started)
10. [Project Structure](#project-structure)
11. [Git and Collaboration Workflow](#git-and-collaboration-workflow)
12. [Supabase Integration Plan](#supabase-integration-plan)
13. [Coding Guidelines](#coding-guidelines)
14. [Testing](#testing)
15. [Security Guidelines](#security-guidelines)
16. [Current Status](#current-status)
17. [Contributing](#contributing)
18. [License](#license)

---

## Project Overview

Legal education that involves understanding complex judgments, legal terminology, statutory provisions and the reasoning behind judicial decisions. CaseWise aims to simplify this process by presenting legal material in a structured, readable, and student friendly format.

Instead of relying exclusively on lengthy textbooks or unstructured online resources, students will be able to explore case studies, understand their legal significance, practise critical thinking, and monitor their learning progress.

The application is being developed for iOS using SwiftUI, with Supabase planned as the backend platform.

### Target Users

- Undergraduate law students.
- Students studying Criminal Law and related subjects.
- Learners who want to understand important judgments and legal principles.
- Students looking for a structured way to revise and practise legal concepts.

### Initial Scope

The initial MVP will focus on the user interface, navigation, core learning flows, and sample legal content. Backend-dependent features will initially use mock or local data where appropriate.

---

## Problem Statement

Students often encounter difficulties when studying legal cases because of lengthy judgments, complex terminology, scattered learning resources, and the challenge of identifying the most important legal principles.

CaseWise aims to address these challenges by providing a structured learning experience in which students can discover cases, read concise case explanations, understand legal principles, and practise applying their knowledge.

---

## Project Goals

1. Build a clean, intuitive, and accessible iOS application.
2. Organize legal learning around cases, topics, and structured lessons.
3. Make legal material easier to read and revise.
4. Provide quizzes and critical-thinking exercises.
5. Track learning activity and progress.
6. Support multiple languages for legal learning content as the project evolves.
7. Integrate Supabase for authentication and persistent data storage.
8. Establish a maintainable codebase that supports collaborative development.

---

## Key Features

Features are planned for the MVP and subsequent releases. Their implementation status may change during development.

### 1. Authentication

- Sign in with Apple.
- Sign in with Google.
- User profile management.
- Persistent user sessions.

**MVP:** Authentication screens and navigation may use a mock flow until the backend is integrated.

### 2. Home

- Case of the Day.
- Featured or trending legal cases.
- Quick access to learning activities.
- Personalized learning information as the app develops.

### 3. Study

A structured learning area organized around the student's syllabus.

Planned capabilities:

- Subject and topic navigation.
- Syllabus-based learning.
- Case studies grouped into relevant sections.
- Non-syllabus learning and case discovery.
- Reading-friendly case explanations.

### 4. Explore

A discovery area for browsing legal content beyond the student's regular syllabus.

Planned capabilities:

- Browse cases and legal topics.
- Discover featured cases.
- Filter or navigate content using structured categories.
- Read cases in supported languages as content becomes available.

### 5. Case Study Reader

A dedicated reading experience designed to make legal material easier to understand.

Planned case information may include:

- Case title and citation.
- Court and judgment date, where verified.
- Facts of the case.
- Legal issues.
- Arguments and reasoning.
- Judgment and final decision.
- Legal principles established or applied.
- Related cases and concepts.

The precise format will depend on the available and verified legal source material.

### 6. Quizzes and Critical Thinking

- Questions based on cases and legal concepts.
- Answer selection and feedback.
- Results and score summaries.
- Progress tracking as backend functionality becomes available.

### 7. My Learning

- Learning progress.
- Completed cases and lessons.
- Quiz performance.
- Learning history.
- Progress reports as the feature develops.

### 8. Profile and Settings

- Profile details.
- Application preferences.
- Light and dark appearance support.
- Language preferences as supported content becomes available.

### 9. Future Enhancements

Potential future features include personalized learning recommendations, AI-assisted explanations, and more advanced learning analytics. These are exploratory and are not prerequisites for the initial MVP.

---

## Application Structure

The intended high-level navigation is:

1. **Authentication:** Entry into the application.
2. **Home:** Featured cases and learning shortcuts.
3. **Study:** Syllabus-based and structured learning.
4. **Explore:** Discovery of additional legal content.
5. **Case Reader:** Detailed case-study reading.
6. **Quizzes:** Knowledge checks and critical-thinking exercises.
7. **My Learning:** Progress and learning history.
8. **Profile and Settings:** User preferences and account information.

The exact tab arrangement and navigation patterns will follow the approved UI design and may change during implementation.

---

## Technology Stack

| Technology | Purpose | Status |
|---|---|---|
| Swift | Primary programming language | In use |
| SwiftUI | iOS user interface | In use |
| Xcode | Development, building and testing | In use |
| Figma | UI design and reference | Design source |
| Git | Version control | Planned / in setup |
| GitHub | Shared repository and collaboration | Planned / in setup |
| Supabase | Database, authentication and backend services | Planned |
| PostgreSQL | Relational database provided by Supabase | Planned |
| Row Level Security (RLS) | Database access control | Planned |

Additional libraries and dependencies will be documented here as they are selected and integrated.

---

## System Architecture

The intended architecture separates the user interface from the data layer.

### Initial MVP

During initial development, screens can use mock data or local state so the frontend can be developed without depending on a live backend.

### Planned Architecture

```text
CaseWise iOS Application
          |
          v
      SwiftUI Views
          |
          v
    View Models / State
          |
          v
   Service / Repository Layer
          |
          +-------------------+
          |                   |
          v                   v
    Mock Data Source     Supabase Client
                              |
                              v
                    Supabase Backend
                              |
                 +------------+------------+
                 |            |            |
                 v            v            v
             Database     Auth         Storage
           (PostgreSQL)  (Identity)   (If needed)
```

The service or repository layer will allow mock data to be replaced by real backend data without rewriting the entire UI.

This architecture is a design direction; the actual implementation will be documented as the codebase develops.

---

## Development Roadmap

### Phase 1: Repository and Project Setup

- [ ] Create the private GitHub repository.
- [ ] Upload the existing Xcode project.
- [ ] Confirm that the project builds on both developers' machines.
- [ ] Establish the initial `main` branch.
- [ ] Agree on branch and code-review practices.

### Phase 2: MVP Frontend

- [ ] Implement and refine the approved SwiftUI screens.
- [ ] Establish navigation between screens.
- [ ] Add sample legal content.
- [ ] Implement mock-data interactions.
- [ ] Build the case reader.
- [ ] Implement the core study and exploration flows.
- [ ] Add quiz and progress interfaces.
- [ ] Test the application on the iOS Simulator.

### Phase 3: Supabase Setup

- [ ] Create the Supabase project.
- [ ] Define the database schema.
- [ ] Create the initial case and lesson tables.
- [ ] Configure user profiles and authentication.
- [ ] Define Row Level Security policies.
- [ ] Configure development environment settings.

### Phase 4: Backend Integration

- [ ] Integrate Supabase into the iOS project.
- [ ] Replace mock case data with database queries.
- [ ] Implement authentication.
- [ ] Persist learning progress.
- [ ] Save quiz results.
- [ ] Add loading, error, and empty states.
- [ ] Verify that database permissions work correctly.

### Phase 5: MVP Testing and Refinement

- [ ] Test all primary navigation paths.
- [ ] Verify authentication and session handling.
- [ ] Test database reads and writes.
- [ ] Check app behavior under poor network conditions.
- [ ] Fix UI inconsistencies and crashes.
- [ ] Verify privacy and security requirements.
- [ ] Prepare a testable MVP build.

### Phase 6: Future Improvements

- [ ] Expand the verified case library.
- [ ] Add additional supported languages.
- [ ] Improve learning analytics and progress reporting.
- [ ] Evaluate AI-assisted learning features.
- [ ] Prepare for wider testing and distribution.

The roadmap is iterative. Items may be reordered as technical dependencies and user feedback become clearer.

---

## Getting Started

### Prerequisites

Before running the application, ensure that you have:

- A Mac compatible with the required Xcode version.
- Xcode installed.
- Git installed or GitHub Desktop installed.
- Access to the private CaseWise-iOS repository.
- An iOS Simulator runtime compatible with the project.

The exact minimum iOS deployment target and Xcode version will be documented after the initial project configuration is reviewed.

### 1. Clone the Repository

Using Terminal:

```bash
git clone <REPOSITORY_URL>
cd CaseWise-iOS
```

Replace `<REPOSITORY_URL>` with the URL of the private GitHub repository.

Alternatively, use GitHub Desktop to clone the repository.

### 2. Open the Xcode Project

Locate the `.xcodeproj` file and open it in Xcode.

If the project uses an `.xcworkspace` for dependencies, open the workspace instead.

### 3. Configure the Project

- Allow Xcode to resolve project dependencies.
- Select the CaseWise app target.
- Choose an available iOS Simulator.
- Configure your own Apple development team if signing is required.
- Add any required local development configuration without committing secrets.

### 4. Build and Run

In Xcode:

1. Select the appropriate app scheme.
2. Select an iOS Simulator.
3. Press **Run** or use `Command + R`.
4. Verify that the app launches and its implemented screens behave as expected.

Some features may use sample data or placeholders until Supabase integration is completed.

### 5. Pull the Latest Changes

Before beginning work:

```bash
git switch main
git pull origin main
```

Create a feature branch before editing:

```bash
git switch -c feature/your-feature-name
```

Replace `your-feature-name` with a short, descriptive name.

---

## Project Structure

The following is an illustrative structure. The actual directory layout may differ depending on the existing Xcode project.

```text
CaseWise-iOS/
├── CaseWise.xcodeproj/
├── CaseWise/
│   ├── App/
│   │   └── CaseWiseApp.swift
│   ├── Models/
│   │   ├── Case.swift
│   │   ├── Lesson.swift
│   │   └── UserProfile.swift
│   ├── Views/
│   │   ├── Authentication/
│   │   ├── Home/
│   │   ├── Study/
│   │   ├── Explore/
│   │   ├── CaseReader/
│   │   ├── Quizzes/
│   │   ├── Learning/
│   │   └── Profile/
│   ├── ViewModels/
│   ├── Services/
│   ├── Repositories/
│   ├── Resources/
│   │   └── Assets.xcassets/
│   └── Preview Content/
├── Tests/
├── .gitignore
└── README.md
```

Create or reorganize directories only when it makes sense for the existing project. Do not move files solely to match this illustrative tree.

### Suggested Responsibilities

- **App:** Application entry point and root configuration.
- **Models:** Data structures representing cases, lessons, users, and progress.
- **Views:** SwiftUI screens and reusable UI components.
- **ViewModels:** Screen state and presentation logic, where appropriate.
- **Services:** External service integrations, including Supabase.
- **Repositories:** Data-access interfaces and implementations.
- **Resources:** Images, icons, and other application assets.
- **Tests:** Automated tests for application behavior and logic.

---

## Git and Collaboration Workflow

CaseWise is being developed collaboratively. GitHub is the shared source of truth for project code.

### Branching Strategy

- `main`: Stable, integrated version of the app.
- `feature/<name>`: New features and larger changes.
- `fix/<name>`: Bug fixes.

Examples:

```text
main
feature/mvp-ui
feature/supabase
feature/case-reader
fix/navigation-bug
```

Use descriptive branch names rather than working directly on `main` for every change.

### Standard Workflow

1. Pull the latest changes from `main`.
2. Create a feature branch.
3. Make a focused change.
4. Build and test the app.
5. Commit the changes with a descriptive message.
6. Push the branch to GitHub.
7. Open a pull request.
8. Review the changes and resolve conflicts if necessary.
9. Merge into `main` once the change is ready.

### Commit Message Examples

```text
feat: add case reader screen
feat: implement study navigation
feat: add mock case repository
fix: correct tab navigation
fix: handle empty quiz results
refactor: separate case data from views
docs: update setup instructions
```

### Collaboration Rules

- Communicate before changing shared files or restructuring major components.
- Avoid editing the same files simultaneously when possible.
- Pull recent changes before starting new work.
- Never commit passwords, tokens, private keys, or backend secret credentials.
- Do not force-push to shared branches without explicit agreement.
- Keep changes small enough to review and test.

For a small team, pull requests and basic code reviews help prevent accidental regressions without adding unnecessary process.

---

## Supabase Integration Plan

Supabase will provide the backend capabilities required to make CaseWise a persistent, multi-user application.

### Planned Database Entities

| Entity | Purpose |
|---|---|
| `profiles` | User-specific profile information associated with an authenticated user |
| `subjects` | Subjects such as Criminal Law |
| `cases` | Verified legal case metadata and learning content |
| `lessons` | Structured lessons associated with subjects or cases |
| `quiz_questions` | Questions, options and answer metadata |
| `learning_progress` | Per-user progress through cases and lessons |
| `quiz_attempts` | User quiz attempts and results |

This is an initial conceptual schema, not a finalized database migration. Relationships, indexes, constraints, and access policies must be designed before implementation.

### Integration Principles

- Keep UI components independent of direct database queries wherever practical.
- Use a service or repository layer for data access.
- Use mock implementations during frontend development.
- Replace mock implementations with Supabase-backed implementations incrementally.
- Enable and test RLS for tables exposed to the client.
- Associate user-specific records with the authenticated user's identity.
- Validate and handle failures, missing records, and network errors.
- Keep backend-only secrets out of the iOS application.

### Environment Configuration

Supabase configuration will be introduced when the backend is ready.

Local configuration should be kept separate from committed source code where appropriate. A configuration template may be committed with placeholder values, but actual credentials must not be included.

A public client key is not a replacement for database security: access must be controlled through correctly configured authentication and RLS policies.

---

## Coding Guidelines

To keep the project maintainable:

- Follow Swift naming conventions.
- Use clear, descriptive names for views, models, properties, and functions.
- Prefer small, reusable SwiftUI components.
- Separate UI presentation from data-access logic.
- Avoid duplicating the same UI or business logic across screens.
- Use sample data consistently during the MVP stage.
- Handle loading, empty, and error states where relevant.
- Follow Apple's Human Interface Guidelines.
- Maintain visual consistency with the approved Figma designs.
- Keep accessibility in mind, including readable text, sufficient contrast, and usable controls.

Avoid introducing unnecessary dependencies or architecture layers before there is a clear need for them.

---

## Testing

Testing will evolve as the application moves from a frontend prototype to a backend-connected product.

### Current MVP Testing

- Build and launch the application.
- Verify that navigation works.
- Test buttons, pickers, dropdowns, and other interactions.
- Check layouts across supported simulator sizes.
- Confirm that sample data displays correctly.
- Check light and dark appearance where implemented.

### Backend Testing

Once Supabase is integrated:

- Test sign-in and sign-out flows.
- Verify access restrictions between users.
- Test data loading, updates, and persistence.
- Verify quiz result and learning progress storage.
- Test loading, error, and empty states.
- Confirm that unauthorized database access is rejected.

Automated tests will be added for important business logic and application flows as the implementation matures.

---

## Security Guidelines

Security is a requirement, even during MVP development.

- Never commit Supabase service-role keys, private API keys, access tokens, passwords, or signing credentials.
- Do not rely on hiding UI elements as a security mechanism.
- Enforce data access restrictions through Supabase RLS policies.
- Ensure users can access only the records they are authorized to access.
- Do not store sensitive user data unnecessarily.
- Review dependencies and permissions before adding them.
- Use verified legal sources and respect applicable content licensing requirements.

If a secret is accidentally committed, removing it from the latest commit is not sufficient in every case. Revoke or rotate the exposed credential and address the repository history as necessary.

---

## Current Status

**Project stage:** MVP development.

| Component | Status |
|---|---|
| Figma UI design | Existing design reference |
| Initial SwiftUI screens | Implemented; integration and review ongoing |
| GitHub collaboration | Setup in progress |
| MVP navigation and interactions | In development |
| Mock data layer | Planned / in development |
| Supabase project | Planned |
| Database schema | Planned |
| Authentication integration | Planned |
| Persistent learning progress | Planned |
| Automated testing | To be expanded |

Statuses should be updated as features are completed and verified. A screen being designed or implemented does not necessarily mean its backend functionality is complete.

---

## Contributing

Contributions from the project team are welcome.

Before contributing:

1. Ensure you have access to the private repository.
2. Read the setup instructions.
3. Create a feature branch.
4. Make focused changes.
5. Build and test the application.
6. Submit a pull request describing the change.

Pull requests should explain:

- What was changed.
- Why the change was needed.
- Which screens or components are affected.
- How the change was tested.
- Whether any configuration or database changes are required.

Discuss major architectural changes before implementation so that the codebase remains consistent across contributors.

---

## License

No open-source license has been selected yet. Until a license is added, do not assume that this repository or its contents are available for reuse, redistribution, or commercial use.

---

## Acknowledgements

CaseWise is being developed as a student-led iOS project focused on improving the legal learning experience through thoughtful UI design, structured educational content, and modern application development practices.

**CaseWise — Making legal learning clearer, one case at a time.**

