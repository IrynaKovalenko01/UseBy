# UseBy — Never Let Food Go to Waste

UseBy is an iPhone app that helps students and people in shared apartments use their food before it expires. Scan a grocery barcode, and UseBy fills in an estimated expiration date from USDA shelf-life data, reminds you before the item goes bad, and suggests recipes ranked by what's expiring soonest.

📄 **Living Document:** https://docs.google.com/document/d/1Wj61WjFDm5TRLiOZKD9-bY41K7WJUOSo-l7MK2vbJMk/edit?usp=sharing

## Goals

- **Low-effort tracking:** Add groceries by scanning barcodes, with manual entry as a fallback.
- **Automatic expiration estimates:** Estimate expiration dates from USDA FoodKeeper shelf-life data, so users don't type dates.
- **Expiration reminders:** Notify users before items expire.
- **Use-it-first recipes:** Suggest recipes ranked by how soon their ingredients expire.
- **Less food waste:** Help users use groceries before they go bad and save money.

## Team

| Name | Role |
|------|------|
| Iryna Kovalenko | UX/UI Design & Frontend |
| Mohd Ramzan | Backend (API integrations, category mapping) |
| Alex Kuznetsov | Backend & Frontend (data layer) |
| Vaibhav Paranji | Frontend (barcode scan flow) |
| Mikkel Serrantes | Frontend (pantry view, notifications) |
| Tyler Todd | Backend & Frontend (CI, cooking mode) |

## Repository Layout

```
UseBy/
├── UseBy/                     # App source code
│   ├── Models/                # Pantry, shopping-list, and calorie data models
│   ├── Views/                 # SwiftUI screens
│   ├── ContentView.swift      # Main tab view
│   └── UseByApp.swift         # App entry point
├── UseByTests/                # Unit tests (run by CI)
├── UseByUITests/              # UI tests (run locally)
├── UseBy.xcodeproj/           # Xcode project + shared scheme
├── .github/workflows/ci.yml   # CI: runs unit tests on every PR
├── coding-guidelines.md       # Style guide and Git workflow
├── README.md                  # Project overview, setup, and testing guide
└── .gitignore                 # Files Git should not track
```

## Tech Stack

Swift and SwiftUI, SwiftData for on-device storage, VisionKit for barcode scanning, the Open Food Facts API for product lookup, USDA FoodKeeper data for shelf life, and the Spoonacular API for recipes.

## Requirements 

A mac with the most recent version of Xcode or at least version 26.4

## Simulator Setup

Before running UseBy, make sure an iOS Simulator runtime and device are installed.

1. Download an iOS Simulator

- Open Xcode.

- Go to Xcode → Settings → Components (or the Platforms section, depending on your Xcode version).

- Find the iOS Simulator runtime you want to install.

- Click the download/install button next to the runtime and wait for the installation to finish.

- We recommend iOS 26.5 to match the simulator environment used by our CI.

2. Create or verify a simulator

- In Xcode, go to Window → Devices and Simulators.

- Select the Simulators tab.

- Verify that an iPhone simulator (preferably iPhone 17) is available.

- If no simulator is listed, click the + button to create one. Select an iPhone device model and an installed iOS runtime.

3. Select the simulator

- Open UseBy.xcodeproj.

- In the Xcode toolbar, next to the Run button, open the run destination dropdown.

- Select the iPhone simulator.

- Press Command + R or click Run to build and launch UseBy.

- If the simulator does not appear in the run destination list, verify that its iOS runtime is installed and that the simulator is available in Devices and Simulators.

##  How to Build

```bash
git clone https://github.com/IrynaKovalenko01/UseBy.git
cd UseBy
open UseBy.xcodeproj
```

Or just open the folder for UseBy on Xcode itself. Then you can click around and select what files you want to work with or test

## How to Run

With an iPhone simulator selected, press play or run it with (Command + R). The app will open up on the simulator.

- **Pantry Tab:** Add items with the "+" button, or tap an item already shown for details.

- **Scan Tab:** Barcode scanning needs a working iPhone camera with permissions enabled, if you're using the simulator just use manual entry.

- **Cook Tab:** Reccipes on the website come from the Spoonacular API, which requires a API key (it's free). Get one paste it into the 'apiKey' in 'UseBy/APIs/Spoonacular.swift.' Without a key the cook tab will just show an error.
- **Calories Tab:** Log meals manually or log a serving from a recipe suggestion. Set a manual daily target or estimate one for adults using profile details. Profile information and meal logs are stored on-device. Recipe ideas use Spoonacular nutrition when available, with clearly labeled approximate offline suggestions when it is not.

### How expiration estimates work

When adding or editing a food item, go to the
"Pantry" Section.

- Enter manually: Choose your own expiration date.
- Estimate from FoodKeeper: Automatically estimate
  a date based on the food name and storage location.

Changing the storage location (Fridge, Freezer, or
Pantry) automatically recalculates the estimate.

If FoodKeeper cannot find a matching food item or
cannot be reached, UseBy provides a local
estimate instead.

Estimated dates are approximate. Always check the
food packaging date and follow food safety guidance.

## How to Test (command line)

The same command CI runs:

```bash
xcodebuild test \
  -project UseBy.xcodeproj \
  -scheme UseBy \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:UseByTests \
  CODE_SIGNING_ALLOWED=NO
```
## Bug Tracking

We track bugs and tasks with **GitHub Issues**

- **Reporting A Bug:** Open a new issue with steps to reproduce, what you expected, and what happened. Just add a bug label to it.

- **Fixing A Bug:** Reference the issue in your PR description so it closes automatically when merged.

## Testing

The tests you can create/use at your own leisure can be found in the "UseByTests" folder. We'll be using Swift Testing and the formatting is also available within that file but, we'll leave it here as well for an example. (See section "Test Example")

There are also UI tests but, they are well explained within the folder and the overall code is a bit broad to place here.

## How To Test Code Yourself

Open the UseBy project within Xcode. We recommend using the iPhone 17 simulator since that's what the CI uses but, that's up to you. Press, "command + U" or open the "Product" drop down menu and click test. No need to run a full app build every time.

When it's done press, "command + 6" to open your test navigator, green checkmark means you passed. X means a test has failed.

## Test Example

(all of this will be on a swift file, add to UseByTest itself or make a new file)

1. if you're creating a file start with these imports:

```swift
import Testing
import Foundation
@testable import UseBy
```

2. Here is how your function will look:

```swift
@Test func example() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
        // Swift Testing Documentation
        // https://developer.apple.com/documentation/testing
    }

// Here is an apple example 
    @Test func appleSafe(){
         #expect(item(expiringIn: 8).urgency == .safe)
    }
```

3. Test on XCode and make sure it passes, then you can commit and open a PR. Just send a text if nobody has looked/approved yet.

## CI

Whenever you do a pull request to main the CI will begin running on whatever code you’re trying to merge.

Testing begins using a Mac on GitHub’s server side, not your own. It’ll begin downloading your code all on GitHub’s Mac server, build out the app, and run any unit tests we specify within our "UseByTests" folder.

Results of the test will be shown on pull request when it’s done. You’ll see a checkmark if everything is smooth otherwise you’ll get a X so I wouldn’t merge until any errors are resolved.
