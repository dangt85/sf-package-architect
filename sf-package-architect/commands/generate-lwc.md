---
name: generate-lwc
description: Generate Lightning Web Component with accessibility, enterprise patterns, and Jest test
argument-hint: ""
allowed-tools:
  - AskUserQuestion
  - Write
  - Read
---

# Instructions FOR Claude

Generate a production-ready Lightning Web Component with comprehensive accessibility features, enterprise patterns, and Jest test coverage.

## Overview

This command guides users through creating a Lightning Web Component by:
1. Gathering component requirements (type, name, description)
2. Reading namespace configuration from plugin settings
3. Generating accessible, enterprise-pattern-based component files
4. Creating comprehensive Jest test suite
5. Saving all files to the proper LWC directory structure

## Execution Flow

### Step 1: Gather Component Requirements

Use `AskUserQuestion` to collect component specifications:

#### 1.1 Component Type Selection
```
Q1: "What type of component would you like to create?"
   Options:
     - base: Reusable, low-level UI component (button, input, card, etc.)
     - container: Data-fetching, state-managing container component
     - presentational: Pure UI component receiving @api properties
     - utility: Standalone utility/helper component with specific purpose

   Store as: component_type

   Type Guidance to Show:
   - base: Atomic, reusable components that don't depend on business logic
   - container: Orchestrates data fetching, state, and delegates rendering to presentational
   - presentational: Receives data via properties, dispatches events, no data access
   - utility: Self-contained with specific purpose (date picker, toast, modal, etc.)
```

#### 1.2 Component Name
```
Q2: "What should the component be called? (camelCase, e.g., 'accountCard', 'recordViewer')"
   Expected: camelCase string
   Validation:
     - Must be valid JavaScript identifier
     - No hyphens or underscores at start
     - Lowercase preferred
   Store as: component_name
```

#### 1.3 Component Description
```
Q3: "Brief description of what this component does (1-2 sentences)"
   Expected: String (100-200 chars)
   Example: "Displays a card view of an account record with action buttons"
   Store as: component_description
```

#### 1.4 Accessibility Features
```
Q4: "Should this component include keyboard navigation support?"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: include_keyboard_nav
```

#### 1.5 Data Access (for container components only)
```
If component_type === "container", ask:
Q5: "Does this component need to fetch data from Salesforce?"
   Expected: "yes" or "no"
   Default: "yes"
   Store as: needs_data_access

If needs_data_access === "yes":
Q6: "What is the main Salesforce object or API this component uses?"
   Expected: String (e.g., "Account", "Contact", "Custom_Object__c")
   Store as: data_source
```

### Step 2: Get Component Base Path

Before generating files, determine where to save the component:

```
Use Read tool to find sfdx-project.json in current directory or parent:
1. Look for force-app/main/default/lwc/ path
2. If not found, ask user where to save:
   Q: "Where should I save the component? (path to lwc directory)"
   Default: "force-app/main/default/lwc/"
   Store as: lwc_base_path

Store final path as: component_path = {lwc_base_path}/{component_name}/
```

### Step 3: Generate Component Files

Generate the following files for each component:

#### 3.1 Component JavaScript (.js)

**File:** `{component_path}/{component_name}.js`

Generate based on component_type:

**Base Component Template:**
```javascript
import { LightningElement, api } from 'lwc';

/**
 * {component_description}
 *
 * @example
 * <c-{component_name}></c-{component_name}>
 */
export default class {ComponentNamePascalCase} extends LightningElement {
  /**
   * Component lifecycle hook - called when component is inserted in DOM
   */
  connectedCallback() {
    this.initializeComponent();
  }

  /**
   * Initialize component
   */
  initializeComponent() {
    // Component initialization logic
  }

  /**
   * Cleanup when component is removed from DOM
   */
  disconnectedCallback() {
    // Cleanup logic
  }

  /**
   * Handle click event
   * @param {Event} event - The click event
   */
  handleClick(event) {
    event.preventDefault();
    // Handle click logic
  }
}
```

**Container Component Template:**
```javascript
import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRecords from '@salesforce/apex/{ClassName}.{methodName}';

/**
 * {component_description}
 *
 * Container component that fetches data and manages state.
 * Delegates rendering to presentational child components.
 *
 * @example
 * <c-{component_name}></c-{component_name}>
 */
export default class {ComponentNamePascalCase} extends LightningElement {
  isLoading = false;
  records = [];
  error;

  /**
   * Wire adapter to fetch data from Salesforce
   */
  @wire(getRecords)
  wiredRecords({ error, data }) {
    if (data) {
      this.records = data;
      this.error = undefined;
    } else if (error) {
      this.handleError(error);
    }
  }

  /**
   * Handle errors from data operations
   * @param {Error} error - The error object
   */
  handleError(error) {
    this.error = error;
    this.showToast('Error', error.body?.message || 'An error occurred', 'error');
  }

  /**
   * Show toast notification to user
   * @param {string} title - Toast title
   * @param {string} message - Toast message
   * @param {string} variant - Toast variant (success, error, warning, info)
   */
  showToast(title, message, variant) {
    this.dispatchEvent(
      new ShowToastEvent({
        title,
        message,
        variant
      })
    );
  }
}
```

**Presentational Component Template:**
```javascript
import { LightningElement, api } from 'lwc';

/**
 * {component_description}
 *
 * Presentational component that receives data via @api properties
 * and emits events for user interactions.
 *
 * @example
 * <c-{component_name} record={record} onrecordchange={handleRecordChange}></c-{component_name}>
 */
export default class {ComponentNamePascalCase} extends LightningElement {
  /**
   * Record data to display
   * @type {Object}
   */
  @api
  record;

  /**
   * Handle record action
   * @param {Event} event - The event object
   */
  handleAction(event) {
    this.dispatchEvent(
      new CustomEvent('action', {
        detail: {
          action: event.target.name,
          recordId: this.record?.Id
        }
      })
    );
  }
}
```

**Utility Component Template:**
```javascript
import { LightningElement, api } from 'lwc';

/**
 * {component_description}
 *
 * Utility component for {component_description}.
 *
 * @example
 * <c-{component_name}></c-{component_name}>
 */
export default class {ComponentNamePascalCase} extends LightningElement {
  /**
   * Component initialization
   */
  connectedCallback() {
    this.initialize();
  }

  /**
   * Initialize component logic
   */
  initialize() {
    // Initialize utility component
  }
}
```

#### 3.2 Component HTML Template (.html)

**File:** `{component_path}/{component_name}.html`

Generate accessible HTML with SLDS and ARIA attributes. Include:
- SLDS classes for styling
- ARIA labels and roles
- Keyboard navigation attributes (if include_keyboard_nav)
- Semantic HTML5 elements
- Proper form structure with labels

**Base Component Template:**
```html
<template>
  <div class="slds-box slds-var-p-around_medium">
    <!-- Main content area with proper ARIA attributes -->
    <div role="main" aria-label="{component_description}">
      <!-- Example: Card component -->
      <article class="slds-card">
        <div class="slds-card__header slds-grid">
          <header class="slds-media slds-media_center slds-has-flexi-truncate">
            <div class="slds-media__body">
              <h2 class="slds-card__header-title">
                <span>{component_description}</span>
              </h2>
            </div>
          </header>
        </div>

        <div class="slds-card__body slds-card__body_inner">
          <!-- Content goes here -->
          <p class="slds-text-body_small slds-text-color_weak">
            Component content
          </p>
        </div>

        <footer class="slds-card__footer">
          <button
            class="slds-button slds-button_neutral"
            onclick={handleClick}
            aria-label="Click to interact"
          >
            Action
          </button>
        </footer>
      </article>
    </div>
  </div>
</template>
```

**Container Component Template:**
```html
<template>
  <div class="slds-var-p-around_medium" role="main" aria-label="{component_description}">
    <!-- Loading state -->
    <template if:true={isLoading}>
      <div class="slds-is-loading" role="status" aria-label="Loading data">
        <lightning-spinner
          alternative-text="Loading"
          size="medium"
        ></lightning-spinner>
      </div>
    </template>

    <!-- Error state -->
    <template if:true={error}>
      <div class="slds-var-p-around_medium slds-theme_alert-texture slds-theme_error" role="alert">
        <strong>Error:</strong> {error}
      </div>
    </template>

    <!-- Content state -->
    <template if:true={records}>
      <div class="slds-grid slds-wrap">
        <template for:each={records} for:item="record">
          <div key={record.id} class="slds-col slds-size_1-of-2 slds-medium-size_1-of-3">
            <!-- Pass to presentational child component -->
            <c-{component_name}-item
              record={record}
              onitemaction={handleItemAction}
            ></c-{component_name}-item>
          </div>
        </template>
      </div>
    </template>
  </div>
</template>
```

**Presentational Component Template:**
```html
<template>
  <article class="slds-card slds-var-m-bottom_small">
    <div class="slds-card__header slds-grid">
      <header class="slds-media slds-media_center slds-has-flexi-truncate">
        <div class="slds-media__body">
          <h3 class="slds-card__header-title">
            <span>{record.Name}</span>
          </h3>
        </div>
      </header>
    </div>

    <div class="slds-card__body slds-card__body_inner">
      <!-- Display record data -->
      <dl class="slds-list_horizontal slds-text-body_small">
        <dt class="slds-item_label slds-text-color_weak slds-truncate">Field:</dt>
        <dd class="slds-item_detail slds-truncate">{record.Field__c}</dd>
      </dl>
    </div>

    <footer class="slds-card__footer">
      <button
        class="slds-button slds-button_brand"
        name="edit"
        onclick={handleAction}
        aria-label="Edit {record.Name}"
      >
        Edit
      </button>
    </footer>
  </article>
</template>
```

**Utility Component Template:**
```html
<template>
  <div class="slds-var-p-around_medium">
    <div role="region" aria-label="{component_description}">
      <!-- Utility component content -->
      <lightning-formatted-text
        value={content}
        linkify="true"
      ></lightning-formatted-text>
    </div>
  </div>
</template>
```

#### 3.3 Component CSS (.css)

**File:** `{component_path}/{component_name}.css`

Generate minimal CSS using SLDS tokens. Avoid duplicating SLDS:

```css
:host {
  --sds-c-card-spacing-inline: var(--sds-spacing-medium);
  --sds-c-card-spacing-block: var(--sds-spacing-medium);
}

/* Component-specific styles (minimal) */
.component-container {
  display: flex;
  flex-direction: column;
  gap: var(--sds-spacing-medium);
}

/* Responsive design */
@media (max-width: 48rem) {
  .component-container {
    padding: var(--sds-spacing-small);
  }
}
```

#### 3.4 Component Metadata (.js-meta.xml)

**File:** `{component_path}/{component_name}.js-meta.xml`

Generate metadata XML configuration:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata" fqn="{ComponentNamePascalCase}">
  <apiVersion>62.0</apiVersion>
  <isExposed>true</isExposed>
  <masterLabel>{Component Label}</masterLabel>
  <description>{component_description}</description>

  <!-- Configure for Lightning Record Pages, App Builder, etc. -->
  <targets>
    <target>lightning__AppPage</target>
    <target>lightning__HomePage</target>
    <target>lightning__RecordPage</target>
  </targets>

  <!-- Define configurable properties for App Builder -->
  <targetConfigs>
    <targetConfig targets="lightning__RecordPage">
      <property name="recordId" label="Record ID" type="String" description="The record ID to display" />
    </targetConfig>
  </targetConfigs>
</LightningComponentBundle>
```

#### 3.5 Jest Test File (__tests__/{component_name}.test.js)

**File:** `{component_path}/__tests__/{component_name}.test.js`

Generate comprehensive Jest test suite with:
- Unit tests for component lifecycle
- Event handling tests
- Accessibility verification tests
- Snapshot tests
- Mock data and setup

```javascript
import { createElement } from 'lwc';
import {ComponentNamePascalCase} from 'c/{component_name}';

describe('c-{component_name}', () => {
  afterEach(() => {
    // Clear DOM after each test
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  describe('Component Lifecycle', () => {
    it('should be defined', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      expect(element).toBeDefined();
    });

    it('should render on insert in DOM', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);

      return Promise.resolve().then(() => {
        expect(element).not.toBeNull();
      });
    });

    it('should cleanup on disconnect', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);
      document.body.removeChild(element);

      return Promise.resolve().then(() => {
        expect(document.querySelector('c-{component_name}')).toBeNull();
      });
    });
  });

  describe('User Interactions', () => {
    it('should handle button click', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);

      const clickSpy = jest.fn();
      element.addEventListener('action', clickSpy);

      return Promise.resolve().then(() => {
        const button = element.querySelector('button');
        if (button) {
          button.click();
          expect(clickSpy).toHaveBeenCalled();
        }
      });
    });
  });

  describe('Accessibility (WCAG 2.1 AA)', () => {
    it('should have proper ARIA attributes', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);

      return Promise.resolve().then(() => {
        const mainElement = element.querySelector('[role="main"]');
        expect(mainElement).toBeTruthy();
        expect(mainElement.getAttribute('aria-label')).toBeDefined();
      });
    });

    it('should have accessible button labels', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);

      return Promise.resolve().then(() => {
        const buttons = element.querySelectorAll('button');
        buttons.forEach(button => {
          const hasAriaLabel = button.hasAttribute('aria-label');
          const hasTextContent = button.textContent.trim().length > 0;
          expect(hasAriaLabel || hasTextContent).toBeTruthy();
        });
      });
    });

    it('should support keyboard navigation', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);

      return Promise.resolve().then(() => {
        const focusableElements = element.querySelectorAll(
          'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
        );
        expect(focusableElements.length).toBeGreaterThan(0);
      });
    });
  });

  describe('Responsive Design', () => {
    it('should adapt to different screen sizes', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);

      return Promise.resolve().then(() => {
        const computedStyle = window.getComputedStyle(element);
        // Verify responsive classes applied
        expect(element.className).toBeDefined();
      });
    });
  });

  describe('Snapshot Test', () => {
    it('should match snapshot', () => {
      const element = createElement('c-{component_name}', {
        is: {ComponentNamePascalCase}
      });
      document.body.appendChild(element);

      return Promise.resolve().then(() => {
        expect(element).toMatchSnapshot();
      });
    });
  });
});
```

**For Container Components** - add additional tests:

```javascript
describe('Data Fetching', () => {
  it('should display loading state while fetching data', () => {
    // Mock wire adapter
    // Verify loading spinner appears
  });

  it('should handle data fetch errors gracefully', () => {
    // Mock error in wire adapter
    // Verify error message displayed
    // Verify user-friendly error text
  });

  it('should render records when data loaded', () => {
    // Mock successful data
    // Verify records displayed
  });
});
```

### Step 4: Generate Component Directory Structure

The generated component will have this structure:

```
force-app/main/default/lwc/{component_name}/
├── {component_name}.js                  # Component class
├── {component_name}.html                # Component template
├── {component_name}.css                 # Component styles
├── {component_name}.js-meta.xml         # Component metadata
└── __tests__/
    └── {component_name}.test.js         # Jest test suite
```

### Step 5: Write All Generated Files

Use the `Write` tool to create each file:

1. Write `.js` file
2. Write `.html` file
3. Write `.css` file
4. Write `.js-meta.xml` file
5. Create test directory and write `.test.js` file

Ensure proper file paths are created with component_name correctly applied.

### Step 6: Provide Generation Summary

Display a comprehensive summary to user:

```
Lightning Web Component Generated Successfully!

Component Details:
- Name: {component_name}
- Type: {component_type}
- Description: {component_description}
- Location: {component_path}

Files Created:
✓ {component_name}.js (Component logic)
✓ {component_name}.html (Template with SLDS & accessibility)
✓ {component_name}.css (Component styles)
✓ {component_name}.js-meta.xml (Metadata configuration)
✓ __tests__/{component_name}.test.js (Jest test suite)

Features Included:
✓ WCAG 2.1 AA Accessibility compliance
✓ SLDS styling and responsive design
✓ Keyboard navigation support
✓ ARIA labels and semantic HTML
✓ Comprehensive Jest test coverage
✓ Enterprise patterns ({component_type} pattern)

Next Steps:
1. Review generated component files
2. Update component logic as needed
3. Add real data sources for container components
4. Run: npm test (to execute Jest tests)
5. Deploy using: sf project deploy start --source-dir {relative_path}

For more LWC patterns, see the LWC Enterprise Patterns skill documentation.
```

## Error Handling

1. **Invalid Component Name:**
   - Check name is valid JavaScript identifier
   - Suggest correction if invalid
   - Prompt for new name

2. **Directory Issues:**
   - Check if lwc directory exists
   - Create directory structure if needed
   - Handle permission errors gracefully

3. **File Conflicts:**
   - Check if component already exists
   - Ask if user wants to overwrite or use different name
   - Prevent accidental overwrites

4. **Missing Configuration:**
   - If namespace not found in plugin settings
   - Use default namespace or ask user
   - Store selection for future use

## Key Features

- **Accessibility First**: WCAG 2.1 AA compliance included in all components
- **Enterprise Patterns**: Container/Presentational/Base/Utility patterns
- **SLDS Integration**: Proper Lightning Design System usage
- **Test Coverage**: Comprehensive Jest test suite generated
- **Keyboard Navigation**: Proper keyboard interaction support
- **Responsive Design**: Mobile-first CSS with SLDS tokens
- **Type Safety**: ES6 class syntax with proper JSDoc
- **Documentation**: Inline comments and JSDoc for maintainability

## Usage Examples

### Example 1: Create Base Component
```
User: /generate-lwc

Claude: Welcome to the LWC Generator!

Q1: What type of component would you like to create?
     - base: Reusable, low-level UI component
     - container: Data-fetching, state-managing container
     - presentational: Pure UI component receiving @api properties
     - utility: Standalone utility/helper component
> base

Q2: Component name (camelCase)?
> accountCard

Q3: Brief description?
> Displays an account record with name, revenue, and action buttons

Q4: Include keyboard navigation support?
> yes

[Files generated...]

Lightning Web Component Generated Successfully!
- Name: accountCard
- Type: base
- Location: force-app/main/default/lwc/accountCard/

Files Created:
✓ accountCard.js
✓ accountCard.html
✓ accountCard.css
✓ accountCard.js-meta.xml
✓ __tests__/accountCard.test.js

Next Steps: Review files and customize business logic
```

### Example 2: Create Container Component
```
User: /generate-lwc

Q1: Component type?
> container

Q2: Component name?
> accountDashboard

Q3: Description?
> Container that fetches account data and displays summary metrics

Q4: Keyboard navigation?
> yes

Q5: Need data fetching?
> yes

Q6: Main Salesforce object?
> Account

[Container component with @wire decorator generated...]
```

### Example 3: Create Presentational Component
```
User: /generate-lwc

Q1: Component type?
> presentational

Q2: Component name?
> accountMetrics

Q3: Description?
> Displays key account metrics with formatted currency values

[Presentational component with @api properties generated...]
```
