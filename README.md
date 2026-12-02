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

### How the pieces connect

1. **SwiftUI views** show the screens and handle taps.
2. **VisionKit** reads a barcode and sends the code to **Open Food Facts**, which returns the product name and category.
3. The name and storage location go to **USDA FoodKeeper** to estimate a use-by date. If it can't be reached, the app uses a local estimate.
4. Items are saved on the phone with **SwiftData**, and the pantry list updates automatically. Saving an item also schedules **expiration reminders** with iOS notifications.
5. The **Cookbook** sends your soonest-expiring items to **Spoonacular** and ranks the recipes it returns by how urgently their ingredients need to be used.

## Requirements 

- A mac with the most recent version of Xcode or at least version 26.4
- macOS 26.6 or later: current Xcode versions won't install on older macOS, so update macOS first
- 50 GB of Free Disk (Xcode and iOS simulator)
- You'll also need to download the iOS 26.5 Simulator runtime (see Simulator Setup below)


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

## UseBy User Guide

1. Managing Your Pantry

- The Pantry tab displays the food items currently stored in your pantry, refrigerator, or freezer.

 1.1 Adding an Item

-- Open the Pantry tab.

-- Select the Add Item button.

-- Enter the item's name, category, storage location, quantity, and expiration date.

-- If available, scan the item's barcode to retrieve product information.

-- Save the item to add it to your pantry.

-- Expiration dates may be entered manually or estimated using available product information.

  1.2 Editing an Item

-- Select an item from your pantry to open its details.

-- Select Edit.

-- Update the item's information, including its quantity, storage location, or expiration date.

-- Save your changes.

 1.3 Discarding an Item

-- Open the item's details.

-- Select the option to discard or remove the item.

-- Confirm the removal if prompted.

-- Discarding an item removes it from your pantry inventory.

2. Managing Your Shopping List

- The Shopping tab helps you keep track of food and groceries you need to purchase.

2.1 Adding Items to Your Shopping List

-- Add items to your shopping list when you need to restock your pantry. Items can be added from the available shopping-list interface or through supported pantry-item actions.

-- Editing Shopping List Items

-- Select a shopping-list item to update its information, such as its name or quantity, when those options are available.

2.2 Transferring Purchased Items to Your Pantry

-- After purchasing groceries, you can transfer shopping-list items into your pantry rather than manually creating them again.

-- Open the Shopping tab.

-- Select the purchased item.

-- Choose the option to add it to your pantry.

-- Review or enter the item's pantry information, including its quantity, storage location, and expiration date.

-- Confirm adding the item.

-- The purchased item is added to your pantry, and the shopping list is updated accordingly. If prompted, you may choose whether any remaining quantity should stay on the shopping list.

3. Understanding Expiration Statuses

Each Status is shown in a certain color:
Expired = Purple
0-2 Days = Red
3-7 Days = Yellow
8+ Days = Green

UseBy displays expiration information to help you prioritize which foods to consume.

Expired:

- The estimated or entered expiration date has passed.

Today:

- The item reaches its expiration date today.

1 day left:

- The item is expected to expire tomorrow.

(some number) Days left:

- The item has more than one day remaining before its expiration date.

-- Expiration estimates may be based on product information and general storage guidelines when exact information is unavailable.

-- Estimated expiration dates are intended as reminders and are not guarantees of food safety. Always inspect food appropriately and follow food-safety guidance.

5. Barcode Scanning

- Use the Scan tab to scan a food product's barcode when supported.

- Scanning may help retrieve product information and simplify adding items to your pantry. Product information availability depends on the external database.

6. Recipes

- The Cook tab provides access to recipe-related functionality.

- Recipe features require an API key and an internet connection.

7. Notifications

- UseBy will send notifications prior to an item's expiration. When prompted, please allow notifications if desired.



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

We track bugs with **GitHub Issues**. Anyone can report one, no labels needed:

1. Go to the **Issues** tab and click **New issue**.
2. Choose the **Bug report** template. It asks for:
   - Steps to reproduce
   - Expected result vs. actual result
   - Device (iPhone model or simulator) and iOS version
   - A screenshot, if you have one
3. Click **Create**. The template adds the `bug` label for you.

**Fixing a bug:** write `Fixes #<number>` in your pull request description so the issue closes automatically when it's merged.

## Testing

The tests you can create/use at your own leisure can be found in the "UseByTests" folder. We'll be using Swift Testing and the formatting is also available within that file but, we'll leave it here as well for an example. (See section "Test Example")

There are also UI tests in the UseByUITests folder. Press command + U in Xcode and it'll run both the unit and UI tests as well.

## How To Test Code Yourself

Open the UseBy project within Xcode. We recommend using the iPhone 17 simulator since that's what the CI uses but, that's up to you. Press, "command + U" or open the "Product" drop down menu and click test. No need to run a full app build every time.

When it's done press, "command + 6" to open your test navigator, green checkmark means you passed. X means a test has failed.

## Test Example

Locations: 
-  You can add onto an already existing test file within UseByTests
- Create a new file **(be sure to include the struct and helper below)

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

// You'll need this helper before writing a test
@MainActor
struct MyNewTests {

    // this helper creates an Apple that will expire x days from now
    func item(expiringIn days: Int) -> PantryItem {
        var expiration = Date.now
        if let date = Calendar.current.date(byAdding: .day, value: days, to: .now) {
            expiration = date
        }
        return PantryItem(name: "Apple", category: "Produce", storage: .fridge,
                          quantity: 1, expiryDate: expiration)
    }

    // Here is an apple example 
    @Test func appleSafe(){
         #expect(item(expiringIn: 8).urgency == .safe)
    }
}
```

3. Test on XCode and make sure it passes, then you can commit and open a PR. Just send a text if nobody has looked/approved yet.

## CI

GitHub Actions automatically runs the `UseByTests` unit test suite whenever
changes are submitted through the configured workflow.

UI tests are not currently executed through CI and should be run locally.
Run in Xcode before submitting a pull request.

