# Jest Testing Patterns for Lightning Web Components

## Overview

Comprehensive testing patterns for LWC using Jest and sfdx-lwc-jest. This guide covers unit testing strategies, mocking techniques, and best practices for achieving high test coverage and quality.

## Test Structure

### Basic Test Setup

```javascript
import { createElement } from 'lwc';
import ComponentName from 'c/componentName';

describe('c-component-name', () => {
  afterEach(() => {
    // Clean up DOM after each test
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }

    // Clear all mocks
    jest.clearAllMocks();
  });

  it('should describe expected behavior', () => {
    // Arrange - Set up test data and component
    const element = createElement('c-component-name', {
      is: ComponentName
    });

    // Act - Perform actions
    document.body.appendChild(element);

    // Assert - Verify outcomes
    expect(element).toBeDefined();
  });
});
```

### Test Organization

Organize tests by feature or functionality:

```javascript
describe('c-component-name', () => {
  describe('Rendering', () => {
    // Tests for initial render and display
  });

  describe('User Interactions', () => {
    // Tests for clicks, inputs, etc.
  });

  describe('Data Loading', () => {
    // Tests for wire adapters and Apex calls
  });

  describe('Event Handling', () => {
    // Tests for event dispatch and handling
  });

  describe('Accessibility', () => {
    // Tests for ARIA, keyboard navigation
  });

  describe('Edge Cases', () => {
    // Tests for error states, null values, etc.
  });
});
```

## Mocking Strategies

### Mocking Apex Methods

```javascript
import getAccounts from '@salesforce/apex/AccountController.getAccounts';

// Mock the Apex import
jest.mock(
  '@salesforce/apex/AccountController.getAccounts',
  () => ({ default: jest.fn() }),
  { virtual: true }
);

describe('c-account-list', () => {
  it('should call Apex method with correct parameters', async () => {
    const mockAccounts = [
      { Id: '001', Name: 'Acme' },
      { Id: '002', Name: 'Globex' }
    ];

    // Set mock return value
    getAccounts.mockResolvedValue(mockAccounts);

    const element = createElement('c-account-list', {
      is: AccountList
    });
    document.body.appendChild(element);

    // Trigger method that calls Apex
    await element.loadAccounts();

    // Verify Apex called correctly
    expect(getAccounts).toHaveBeenCalledTimes(1);
    expect(getAccounts).toHaveBeenCalledWith({ limit: 10 });
  });

  it('should handle Apex errors', async () => {
    const mockError = {
      body: { message: 'Database error' }
    };

    getAccounts.mockRejectedValue(mockError);

    const element = createElement('c-account-list', {
      is: AccountList
    });
    document.body.appendChild(element);

    await element.loadAccounts();

    // Verify error handling
    const errorMessage = element.shadowRoot.querySelector('.error-message');
    expect(errorMessage).not.toBeNull();
    expect(errorMessage.textContent).toContain('Database error');
  });
});
```

### Mocking Wire Adapters

```javascript
import { getRecord } from 'lightning/uiRecordApi';

// Mock wire adapter
jest.mock('lightning/uiRecordApi', () => ({
  getRecord: jest.fn()
}), { virtual: true });

// Import emit function
import { emit } from '@salesforce/sfdx-lwc-jest';

describe('c-record-viewer', () => {
  it('should display record data from wire adapter', async () => {
    const mockRecord = {
      id: '001',
      fields: {
        Name: { value: 'Test Account' },
        Industry: { value: 'Technology' }
      }
    };

    const element = createElement('c-record-viewer', {
      is: RecordViewer
    });
    element.recordId = '001';
    document.body.appendChild(element);

    // Emit data to wire adapter
    emit('getRecord', { data: mockRecord });

    // Wait for DOM updates
    await Promise.resolve();

    const name = element.shadowRoot.querySelector('.record-name');
    expect(name.textContent).toBe('Test Account');
  });

  it('should handle wire adapter error', async () => {
    const mockError = {
      body: { message: 'Record not found' }
    };

    const element = createElement('c-record-viewer', {
      is: RecordViewer
    });
    element.recordId = '001';
    document.body.appendChild(element);

    // Emit error to wire adapter
    emit('getRecord', { error: mockError });

    await Promise.resolve();

    const error = element.shadowRoot.querySelector('.error-message');
    expect(error).not.toBeNull();
  });
});
```

### Mocking Lightning Navigation Service

```javascript
import { NavigationMixin } from 'lightning/navigation';

// Mock NavigationMixin
jest.mock('lightning/navigation', () => {
  const NavigationMixin = jest.fn((Base) => {
    return class extends Base {
      [NavigationMixin.Navigate] = jest.fn();
    };
  });
  NavigationMixin.Navigate = Symbol('Navigate');
  return { NavigationMixin };
});

describe('c-navigation-component', () => {
  it('should navigate to record page', () => {
    const element = createElement('c-navigation-component', {
      is: NavigationComponent
    });
    document.body.appendChild(element);

    const button = element.shadowRoot.querySelector('button');
    button.click();

    const { navigate } = element[NavigationMixin.Navigate];
    expect(navigate).toHaveBeenCalledWith({
      type: 'standard__recordPage',
      attributes: {
        recordId: '001',
        actionName: 'view'
      }
    });
  });
});
```

### Mocking Platform Events and Pub-Sub

```javascript
import { publish, subscribe, MessageContext } from 'lightning/messageService';
import SAMPLE_CHANNEL from '@salesforce/messageChannel/SampleChannel__c';

jest.mock('lightning/messageService', () => ({
  publish: jest.fn(),
  subscribe: jest.fn(),
  MessageContext: jest.fn()
}), { virtual: true });

describe('c-message-publisher', () => {
  it('should publish message', () => {
    const element = createElement('c-message-publisher', {
      is: MessagePublisher
    });
    document.body.appendChild(element);

    const button = element.shadowRoot.querySelector('button');
    button.click();

    expect(publish).toHaveBeenCalledWith(
      undefined, // messageContext
      SAMPLE_CHANNEL,
      { recordId: '001' }
    );
  });
});

describe('c-message-subscriber', () => {
  it('should subscribe to message channel', () => {
    const element = createElement('c-message-subscriber', {
      is: MessageSubscriber
    });
    document.body.appendChild(element);

    expect(subscribe).toHaveBeenCalledWith(
      undefined, // messageContext
      SAMPLE_CHANNEL,
      expect.any(Function)
    );
  });
});
```

### Mocking User Permissions

```javascript
import hasPermission from '@salesforce/userPermission/CustomPermission';

jest.mock('@salesforce/userPermission/CustomPermission', () => ({
  default: true
}), { virtual: true });

describe('c-permission-gated-component', () => {
  it('should show content when user has permission', () => {
    const element = createElement('c-permission-gated-component', {
      is: PermissionGatedComponent
    });
    document.body.appendChild(element);

    const content = element.shadowRoot.querySelector('.protected-content');
    expect(content).not.toBeNull();
  });
});

// Test without permission
jest.mock('@salesforce/userPermission/CustomPermission', () => ({
  default: false
}), { virtual: true });

describe('c-permission-gated-component without permission', () => {
  it('should hide content when user lacks permission', () => {
    const element = createElement('c-permission-gated-component', {
      is: PermissionGatedComponent
    });
    document.body.appendChild(element);

    const content = element.shadowRoot.querySelector('.protected-content');
    expect(content).toBeNull();
  });
});
```

### Mocking Custom Labels

```javascript
import customLabel from '@salesforce/label/c.CustomLabel';

jest.mock('@salesforce/label/c.CustomLabel', () => ({
  default: 'Mocked Label Value'
}), { virtual: true });

describe('c-label-component', () => {
  it('should display custom label', () => {
    const element = createElement('c-label-component', {
      is: LabelComponent
    });
    document.body.appendChild(element);

    const label = element.shadowRoot.querySelector('.label');
    expect(label.textContent).toBe('Mocked Label Value');
  });
});
```

## Testing Component Interactions

### Testing Events

```javascript
describe('Event Dispatching', () => {
  it('should dispatch custom event with correct detail', () => {
    const element = createElement('c-event-component', {
      is: EventComponent
    });

    const handler = jest.fn();
    element.addEventListener('itemselected', handler);

    document.body.appendChild(element);

    const button = element.shadowRoot.querySelector('button');
    button.click();

    // Verify event called
    expect(handler).toHaveBeenCalledTimes(1);

    // Verify event detail
    expect(handler.mock.calls[0][0].detail).toEqual({
      itemId: '123',
      itemName: 'Test Item'
    });

    // Verify event properties
    expect(handler.mock.calls[0][0].bubbles).toBe(true);
    expect(handler.mock.calls[0][0].composed).toBe(true);
  });

  it('should handle parent event listener', () => {
    const element = createElement('c-parent-component', {
      is: ParentComponent
    });
    document.body.appendChild(element);

    const child = element.shadowRoot.querySelector('c-child-component');
    child.dispatchEvent(new CustomEvent('childaction', {
      detail: { value: 'test' },
      bubbles: true
    }));

    // Verify parent handled event
    const result = element.shadowRoot.querySelector('.result');
    expect(result.textContent).toBe('test');
  });
});
```

### Testing Forms and Input

```javascript
describe('Form Input', () => {
  it('should update property on input change', async () => {
    const element = createElement('c-form-component', {
      is: FormComponent
    });
    document.body.appendChild(element);

    const input = element.shadowRoot.querySelector('lightning-input');
    input.value = 'New Value';
    input.dispatchEvent(new CustomEvent('change', {
      detail: { value: 'New Value' }
    }));

    await Promise.resolve();

    expect(element.inputValue).toBe('New Value');
  });

  it('should validate form on submit', async () => {
    const element = createElement('c-form-component', {
      is: FormComponent
    });
    document.body.appendChild(element);

    const form = element.shadowRoot.querySelector('lightning-form');
    form.dispatchEvent(new CustomEvent('submit'));

    await Promise.resolve();

    const errorMessage = element.shadowRoot.querySelector('.error');
    expect(errorMessage).not.toBeNull();
  });
});
```

### Testing Conditional Rendering

```javascript
describe('Conditional Rendering', () => {
  it('should show loading spinner when isLoading is true', () => {
    const element = createElement('c-conditional-component', {
      is: ConditionalComponent
    });
    element.isLoading = true;
    document.body.appendChild(element);

    const spinner = element.shadowRoot.querySelector('lightning-spinner');
    expect(spinner).not.toBeNull();

    const content = element.shadowRoot.querySelector('.content');
    expect(content).toBeNull();
  });

  it('should show content when isLoading is false', async () => {
    const element = createElement('c-conditional-component', {
      is: ConditionalComponent
    });
    element.isLoading = true;
    document.body.appendChild(element);

    // Change to loaded state
    element.isLoading = false;

    await Promise.resolve();

    const spinner = element.shadowRoot.querySelector('lightning-spinner');
    expect(spinner).toBeNull();

    const content = element.shadowRoot.querySelector('.content');
    expect(content).not.toBeNull();
  });
});
```

## Testing Accessibility

### Testing ARIA Attributes

```javascript
describe('Accessibility', () => {
  it('should have proper aria-label on button', () => {
    const element = createElement('c-accessible-component', {
      is: AccessibleComponent
    });
    document.body.appendChild(element);

    const button = element.shadowRoot.querySelector('button');
    expect(button.getAttribute('aria-label')).toBe('Close dialog');
  });

  it('should have aria-live region for announcements', () => {
    const element = createElement('c-accessible-component', {
      is: AccessibleComponent
    });
    document.body.appendChild(element);

    const liveRegion = element.shadowRoot.querySelector('[aria-live]');
    expect(liveRegion).not.toBeNull();
    expect(liveRegion.getAttribute('aria-live')).toBe('polite');
  });

  it('should set aria-expanded on collapsible section', async () => {
    const element = createElement('c-collapsible-component', {
      is: CollapsibleComponent
    });
    document.body.appendChild(element);

    const toggle = element.shadowRoot.querySelector('.toggle');
    const section = element.shadowRoot.querySelector('[aria-expanded]');

    expect(section.getAttribute('aria-expanded')).toBe('false');

    toggle.click();
    await Promise.resolve();

    expect(section.getAttribute('aria-expanded')).toBe('true');
  });
});
```

### Testing Keyboard Navigation

```javascript
describe('Keyboard Navigation', () => {
  it('should handle Enter key press', () => {
    const element = createElement('c-keyboard-component', {
      is: KeyboardComponent
    });

    const handler = jest.fn();
    element.addEventListener('itemselected', handler);

    document.body.appendChild(element);

    const item = element.shadowRoot.querySelector('.selectable-item');
    item.dispatchEvent(new KeyboardEvent('keydown', {
      key: 'Enter',
      bubbles: true
    }));

    expect(handler).toHaveBeenCalledTimes(1);
  });

  it('should close on Escape key', () => {
    const element = createElement('c-modal-component', {
      is: ModalComponent
    });
    element.isOpen = true;
    document.body.appendChild(element);

    const modal = element.shadowRoot.querySelector('.modal');
    modal.dispatchEvent(new KeyboardEvent('keydown', {
      key: 'Escape',
      bubbles: true
    }));

    expect(element.isOpen).toBe(false);
  });
});
```

## Testing Asynchronous Operations

### Testing Promises

```javascript
describe('Asynchronous Operations', () => {
  it('should handle async data loading', async () => {
    getAccounts.mockResolvedValue([
      { Id: '001', Name: 'Account 1' }
    ]);

    const element = createElement('c-async-component', {
      is: AsyncComponent
    });
    document.body.appendChild(element);

    // Wait for async operation
    await element.loadData();

    // Wait for DOM updates
    await Promise.resolve();

    const items = element.shadowRoot.querySelectorAll('.item');
    expect(items.length).toBe(1);
  });

  it('should handle timeout', async () => {
    jest.useFakeTimers();

    const element = createElement('c-timeout-component', {
      is: TimeoutComponent
    });
    document.body.appendChild(element);

    element.startTimer();

    // Fast-forward time
    jest.advanceTimersByTime(5000);

    await Promise.resolve();

    expect(element.timerComplete).toBe(true);

    jest.useRealTimers();
  });
});
```

### Testing Debouncing

```javascript
describe('Debouncing', () => {
  it('should debounce search input', async () => {
    jest.useFakeTimers();

    const element = createElement('c-search-component', {
      is: SearchComponent
    });
    document.body.appendChild(element);

    const searchMethod = jest.spyOn(element, 'performSearch');

    const input = element.shadowRoot.querySelector('lightning-input');

    // Trigger multiple changes quickly
    input.dispatchEvent(new CustomEvent('change', {
      detail: { value: 'a' }
    }));

    input.dispatchEvent(new CustomEvent('change', {
      detail: { value: 'ab' }
    }));

    input.dispatchEvent(new CustomEvent('change', {
      detail: { value: 'abc' }
    }));

    // Should not call immediately
    expect(searchMethod).not.toHaveBeenCalled();

    // Fast-forward past debounce delay
    jest.advanceTimersByTime(300);

    // Should call once after debounce
    expect(searchMethod).toHaveBeenCalledTimes(1);
    expect(searchMethod).toHaveBeenCalledWith('abc');

    jest.useRealTimers();
  });
});
```

## Coverage Best Practices

### Achieving High Coverage

1. **Test all branches**: Cover if/else, switch cases, ternary operators
2. **Test edge cases**: Null values, empty arrays, boundary conditions
3. **Test error paths**: Exception handling, error states
4. **Test all public methods**: Every `@api` method should be tested
5. **Test event handling**: All event listeners and dispatchers

### Coverage Example

```javascript
// Component with multiple branches
get displayValue() {
  if (!this.value) {
    return 'N/A';
  }

  if (this.value < 0) {
    return 'Negative';
  }

  if (this.value > 100) {
    return 'Over limit';
  }

  return this.value.toString();
}

// Tests covering all branches
describe('displayValue', () => {
  it('should return N/A for null value', () => {
    element.value = null;
    expect(element.displayValue).toBe('N/A');
  });

  it('should return Negative for negative value', () => {
    element.value = -5;
    expect(element.displayValue).toBe('Negative');
  });

  it('should return Over limit for value > 100', () => {
    element.value = 150;
    expect(element.displayValue).toBe('Over limit');
  });

  it('should return string value for normal range', () => {
    element.value = 50;
    expect(element.displayValue).toBe('50');
  });
});
```

## Common Testing Anti-Patterns

### Anti-Pattern: Testing Implementation Details

```javascript
// BAD - Testing internal state
it('should set _internalFlag to true', () => {
  element._internalFlag = true;
  expect(element._internalFlag).toBe(true);
});

// GOOD - Testing observable behavior
it('should display confirmation message when saved', () => {
  element.save();
  const message = element.shadowRoot.querySelector('.confirmation');
  expect(message).not.toBeNull();
});
```

### Anti-Pattern: Not Cleaning Up

```javascript
// BAD - No cleanup
describe('tests', () => {
  it('test 1', () => {
    const element = createElement('c-component', { is: Component });
    document.body.appendChild(element);
    // No cleanup
  });
});

// GOOD - Proper cleanup
describe('tests', () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it('test 1', () => {
    const element = createElement('c-component', { is: Component });
    document.body.appendChild(element);
  });
});
```

### Anti-Pattern: Testing Multiple Behaviors

```javascript
// BAD - Testing too much in one test
it('should do everything', () => {
  // Tests rendering
  // Tests events
  // Tests data loading
  // Tests error handling
});

// GOOD - Focused tests
it('should render correctly', () => { /* ... */ });
it('should dispatch event on click', () => { /* ... */ });
it('should load data on init', () => { /* ... */ });
it('should handle errors', () => { /* ... */ });
```

## Running Tests

### Run All Tests

```bash
npm test
```

### Run Specific Test File

```bash
npm test -- accountCard
```

### Run with Coverage

```bash
npm test -- --coverage
```

### Run in Watch Mode

```bash
npm test -- --watch
```

### Debug Tests

```bash
node --inspect-brk node_modules/.bin/jest --runInBand
```

## Additional Resources

- [sfdx-lwc-jest GitHub](https://github.com/salesforce/sfdx-lwc-jest)
- [Jest Documentation](https://jestjs.io/docs/getting-started)
- [LWC Testing Guide](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.testing)
