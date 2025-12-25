# LWC Enterprise Patterns - Examples

This directory contains complete, working examples of enterprise LWC patterns.

## Container/Presentational Pattern

### Container Component: accountDashboard

Location: `examples/containerComponent/`

**Purpose:** Demonstrates a container component that manages data fetching, state, and business logic.

**Responsibilities:**
- Fetches account and opportunity data using wire adapters
- Manages component state (loading, errors, filters)
- Implements business logic (data transformation, calculations)
- Coordinates child component interactions
- Handles error scenarios

**Key Features:**
- Wire adapter usage with `@wire(getAccountDetails)` and `@wire(getRelatedOpportunities)`
- State management for loading and error states
- Data transformation in `transformAccountData()` and `transformOpportunityData()`
- Computed properties for filtered data and summaries
- Event handling from child components
- Public API method `refresh()` for external control
- Comprehensive error handling

**Testing Strategy:**
- Mock all Apex calls using Jest
- Test data transformation logic
- Verify correct data passed to child components
- Test error handling scenarios
- Test public API methods

### Presentational Component: accountCard

Location: `examples/presentationalComponent/`

**Purpose:** Demonstrates a presentational component focused solely on UI rendering and user interaction.

**Responsibilities:**
- Render account data received via `@api` properties
- Dispatch events for user interactions
- Maintain minimal UI state (edit mode)
- Provide accessible, semantic HTML

**Key Features:**
- No direct Salesforce data access
- No business logic
- Receives all data via `@api` properties (`account`, `summary`)
- Dispatches events: `statusupdate`, `accountselected`, `refresh`
- Implements edit/view mode toggle
- ARIA attributes for accessibility
- Focus management

**Testing Strategy:**
- Test rendering with various prop combinations
- Test event dispatching with correct payloads
- Test user interactions (clicks, form submission)
- Test conditional rendering (edit mode vs view mode)
- Verify accessibility attributes
- No Apex mocking required

## File Structure

### Container Component

```
containerComponent/
├── accountDashboard.js              # Component logic
├── accountDashboard.html            # Minimal template
├── accountDashboard.css             # Basic layout styles
├── accountDashboard.js-meta.xml     # Metadata configuration
└── __tests__/
    └── accountDashboard.test.js     # Jest tests
```

### Presentational Component

```
presentationalComponent/
├── accountCard.js                   # Component logic
├── accountCard.html                 # Rich UI template
├── accountCard.css                  # Detailed styling
├── accountCard.js-meta.xml          # Metadata configuration
└── __tests__/
    └── accountCard.test.js          # Jest tests
```

## Running the Examples

### Deploy to Org

```bash
# Deploy both components
sf project deploy start --source-dir examples/

# Or deploy individually
sf project deploy start --source-dir examples/containerComponent/
sf project deploy start --source-dir examples/presentationalComponent/
```

### Run Tests

```bash
# Run all tests
npm test

# Run specific component tests
npm test -- accountDashboard
npm test -- accountCard

# Run with coverage
npm test -- --coverage
```

## Usage Example

The container and presentational components work together:

```html
<!-- accountDashboard.html (Container) -->
<template>
  <c-account-card
    account={account}
    summary={accountSummary}
    onstatusupdate={handleStatusUpdate}>
  </c-account-card>
</template>
```

The container:
1. Fetches account data
2. Calculates summary statistics
3. Passes data to accountCard via properties
4. Handles statusupdate event from accountCard
5. Updates data and refreshes

The presentational component:
1. Receives account and summary data
2. Renders the UI
3. Dispatches statusupdate event when user saves
4. No knowledge of how data is fetched or saved

## Key Patterns Demonstrated

### Container Component Patterns

1. **Wire Adapter Usage**: Using `@wire` for reactive data fetching
2. **State Management**: Managing loading, error, and data states
3. **Data Transformation**: Business logic for formatting and calculations
4. **Event Coordination**: Handling events from multiple child components
5. **Error Handling**: Comprehensive error management with user feedback
6. **Public API**: Exposing methods for external control

### Presentational Component Patterns

1. **Property-Based API**: All data received via `@api` properties
2. **Event-Driven Communication**: Dispatching CustomEvents for all interactions
3. **Stateless Design**: Minimal state, mostly derived from properties
4. **Accessibility**: ARIA attributes, semantic HTML, keyboard support
5. **Reusability**: Component can be used in different contexts
6. **Testability**: Easy to test without mocking Salesforce

## Benefits of This Pattern

### Separation of Concerns
- Container handles "how" (data fetching, business logic)
- Presentational handles "what" (rendering, user interaction)

### Testability
- Container tests focus on data operations and logic
- Presentational tests focus on UI rendering and events
- Presentational components require minimal mocking

### Reusability
- Presentational components can be reused across different containers
- Same accountCard can display data from different sources

### Maintainability
- Changes to data source only affect container
- UI changes only affect presentational component
- Clear boundaries reduce coupling

## Extending the Examples

### Add More Presentational Components

Create additional presentational components for the dashboard:

```javascript
// In accountDashboard.html
<c-account-card account={account} summary={accountSummary}></c-account-card>
<c-opportunity-list opportunities={filteredOpportunities}></c-opportunity-list>
<c-contact-grid contacts={contacts}></c-contact-grid>
```

### Add State Management

Integrate Lightning Message Service for cross-component communication:

```javascript
// In accountDashboard.js
import { publish, MessageContext } from 'lightning/messageService';
import ACCOUNT_SELECTED from '@salesforce/messageChannel/AccountSelected__c';

handleAccountSelect() {
  publish(this.messageContext, ACCOUNT_SELECTED, {
    accountId: this.recordId
  });
}
```

### Add Caching

Use the service component pattern for data caching:

```javascript
// dataService.js
import { fetchRecords } from 'c/dataService';

async connectedCallback() {
  this.opportunities = await fetchRecords({
    accountId: this.recordId,
    objectType: 'Opportunity'
  });
}
```

## Additional Resources

- See `../SKILL.md` for comprehensive pattern documentation
- See `../references/testing-patterns.md` for advanced testing techniques
- See `../references/state-management.md` for state management strategies
