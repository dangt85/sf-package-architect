# State Management Patterns for Lightning Web Components

## Overview

Effective state management is critical for building scalable LWC applications. This guide covers patterns for managing component state, sharing data between components, and implementing event-driven architectures.

## State Management Approaches

### 1. Local Component State

Use for state that belongs to a single component.

#### Basic State with @track

```javascript
import { LightningElement, track } from 'lwc';

export default class LocalStateComponent extends LightningElement {
  // Simple properties (auto-tracked in modern LWC)
  counter = 0;
  message = 'Hello';

  // Track complex objects if mutation needed
  @track
  settings = {
    theme: 'light',
    notifications: true
  };

  handleIncrement() {
    this.counter++; // Reactive update
  }

  handleToggleTheme() {
    // Mutating tracked object
    this.settings.theme = this.settings.theme === 'light' ? 'dark' : 'light';
  }
}
```

#### Computed Properties

```javascript
export default class ComputedStateComponent extends LightningElement {
  firstName = '';
  lastName = '';

  // Computed property - updates when dependencies change
  get fullName() {
    return `${this.firstName} ${this.lastName}`.trim();
  }

  get hasName() {
    return this.fullName.length > 0;
  }

  handleFirstNameChange(event) {
    this.firstName = event.target.value;
    // fullName and hasName automatically recompute
  }
}
```

#### Immutable State Updates

```javascript
export default class ImmutableStateComponent extends LightningElement {
  items = [];

  addItem(newItem) {
    // BAD - Direct mutation may not trigger reactivity
    // this.items.push(newItem);

    // GOOD - Create new array
    this.items = [...this.items, newItem];
  }

  updateItem(index, updatedItem) {
    // Create new array with updated item
    this.items = this.items.map((item, i) =>
      i === index ? updatedItem : item
    );
  }

  removeItem(index) {
    // Filter creates new array
    this.items = this.items.filter((_, i) => i !== index);
  }
}
```

### 2. Parent-Child State Sharing

Use properties to pass state down and events to communicate changes up.

#### Parent Component

```javascript
// parentComponent.js
import { LightningElement } from 'lwc';

export default class ParentComponent extends LightningElement {
  // State owned by parent
  selectedItems = [];
  filterCriteria = { status: 'active', category: 'all' };

  // Handle event from child
  handleSelectionChange(event) {
    const { itemId, isSelected } = event.detail;

    if (isSelected) {
      this.selectedItems = [...this.selectedItems, itemId];
    } else {
      this.selectedItems = this.selectedItems.filter(id => id !== itemId);
    }

    // Dispatch event for grandparent
    this.dispatchEvent(new CustomEvent('selectionupdated', {
      detail: { selectedItems: this.selectedItems },
      bubbles: true,
      composed: true
    }));
  }

  handleFilterChange(event) {
    // Immutable update
    this.filterCriteria = {
      ...this.filterCriteria,
      ...event.detail
    };
  }
}
```

```html
<!-- parentComponent.html -->
<template>
  <c-filter-bar
    criteria={filterCriteria}
    onfilterchange={handleFilterChange}>
  </c-filter-bar>

  <c-item-list
    selected-items={selectedItems}
    filter={filterCriteria}
    onselectionchange={handleSelectionChange}>
  </c-item-list>
</template>
```

#### Child Component

```javascript
// itemList.js
import { LightningElement, api } from 'lwc';

export default class ItemList extends LightningElement {
  // Receive state from parent
  @api selectedItems = [];
  @api filter;

  handleItemClick(event) {
    const itemId = event.currentTarget.dataset.id;
    const isSelected = this.selectedItems.includes(itemId);

    // Notify parent of change
    this.dispatchEvent(new CustomEvent('selectionchange', {
      detail: {
        itemId,
        isSelected: !isSelected
      }
    }));
  }

  // Computed property based on parent state
  get filteredItems() {
    return this.items.filter(item => {
      if (this.filter.status !== 'all' && item.status !== this.filter.status) {
        return false;
      }
      if (this.filter.category !== 'all' && item.category !== this.filter.category) {
        return false;
      }
      return true;
    });
  }
}
```

### 3. Lightning Message Service (LMS)

Use for communication between unrelated components across the page.

#### Define Message Channel

```xml
<!-- messageChannels/RecordSelected.messageChannel-meta.xml -->
<?xml version="1.0" encoding="UTF-8"?>
<LightningMessageChannel xmlns="http://soap.sforce.com/2006/04/metadata">
    <description>Message channel for record selection events</description>
    <isExposed>true</isExposed>
    <lightningMessageFields>
        <fieldName>recordId</fieldName>
        <description>ID of the selected record</description>
    </lightningMessageFields>
    <lightningMessageFields>
        <fieldName>recordType</fieldName>
        <description>Type of the record (Account, Contact, etc.)</description>
    </lightningMessageFields>
    <masterLabel>Record Selected</masterLabel>
</LightningMessageChannel>
```

#### Publisher Component

```javascript
import { LightningElement, wire } from 'lwc';
import { publish, MessageContext } from 'lightning/messageService';
import RECORD_SELECTED_CHANNEL from '@salesforce/messageChannel/RecordSelected__c';

export default class RecordPublisher extends LightningElement {
  @wire(MessageContext)
  messageContext;

  handleRecordSelect(event) {
    const recordId = event.target.dataset.recordId;
    const recordType = event.target.dataset.recordType;

    // Publish message
    const message = {
      recordId,
      recordType
    };

    publish(this.messageContext, RECORD_SELECTED_CHANNEL, message);
  }
}
```

#### Subscriber Component

```javascript
import { LightningElement, wire } from 'lwc';
import { subscribe, unsubscribe, MessageContext } from 'lightning/messageService';
import RECORD_SELECTED_CHANNEL from '@salesforce/messageChannel/RecordSelected__c';

export default class RecordSubscriber extends LightningElement {
  subscription = null;
  selectedRecordId = null;
  selectedRecordType = null;

  @wire(MessageContext)
  messageContext;

  connectedCallback() {
    this.subscribeToMessageChannel();
  }

  disconnectedCallback() {
    this.unsubscribeFromMessageChannel();
  }

  subscribeToMessageChannel() {
    if (!this.subscription) {
      this.subscription = subscribe(
        this.messageContext,
        RECORD_SELECTED_CHANNEL,
        (message) => this.handleMessage(message)
      );
    }
  }

  unsubscribeFromMessageChannel() {
    if (this.subscription) {
      unsubscribe(this.subscription);
      this.subscription = null;
    }
  }

  handleMessage(message) {
    this.selectedRecordId = message.recordId;
    this.selectedRecordType = message.recordType;

    // Perform actions based on message
    this.loadRecordDetails();
  }
}
```

### 4. Custom Pub-Sub Pattern

Implement custom publish-subscribe for simple scenarios.

#### Pub-Sub Service Module

```javascript
// pubsub.js
/**
 * Simple publish-subscribe implementation for event-driven communication
 */

const events = {};

/**
 * Subscribe to an event
 * @param {string} eventName - Name of the event
 * @param {Function} callback - Function to call when event fires
 * @returns {Object} Subscription object with unsubscribe method
 */
export const subscribe = (eventName, callback) => {
  if (!events[eventName]) {
    events[eventName] = [];
  }

  events[eventName].push(callback);

  // Return subscription object
  return {
    unsubscribe: () => {
      events[eventName] = events[eventName].filter(cb => cb !== callback);
    }
  };
};

/**
 * Publish an event
 * @param {string} eventName - Name of the event
 * @param {*} data - Data to pass to subscribers
 */
export const publish = (eventName, data) => {
  if (!events[eventName]) {
    return;
  }

  events[eventName].forEach(callback => {
    try {
      callback(data);
    } catch (error) {
      console.error(`Error in event handler for ${eventName}:`, error);
    }
  });
};

/**
 * Clear all subscriptions for an event
 * @param {string} eventName - Name of the event
 */
export const clear = (eventName) => {
  if (eventName) {
    delete events[eventName];
  } else {
    Object.keys(events).forEach(key => delete events[key]);
  }
};
```

#### Publisher Using Pub-Sub

```javascript
import { LightningElement } from 'lwc';
import { publish } from 'c/pubsub';

export default class CustomPublisher extends LightningElement {
  handleDataChange(event) {
    const data = {
      id: event.target.dataset.id,
      value: event.target.value,
      timestamp: Date.now()
    };

    // Publish to custom channel
    publish('dataChanged', data);
  }
}
```

#### Subscriber Using Pub-Sub

```javascript
import { LightningElement } from 'lwc';
import { subscribe } from 'c/pubsub';

export default class CustomSubscriber extends LightningElement {
  subscription = null;
  receivedData = null;

  connectedCallback() {
    // Subscribe to custom channel
    this.subscription = subscribe('dataChanged', (data) => {
      this.handleDataChanged(data);
    });
  }

  disconnectedCallback() {
    // Unsubscribe to prevent memory leaks
    if (this.subscription) {
      this.subscription.unsubscribe();
    }
  }

  handleDataChanged(data) {
    this.receivedData = data;

    // Perform actions based on received data
    console.log('Received data:', data);
  }
}
```

### 5. Service Component Pattern

Create shared service modules for data management and caching.

#### Data Service Module

```javascript
// dataService.js
import getRecords from '@salesforce/apex/DataController.getRecords';
import updateRecord from '@salesforce/apex/DataController.updateRecord';

/**
 * Shared data service for managing records
 * Implements caching and request deduplication
 */

// Cache storage
const cache = new Map();
const CACHE_TTL = 5 * 60 * 1000; // 5 minutes

// In-flight request tracking
const inFlightRequests = new Map();

/**
 * Fetch records with caching
 * @param {Object} params - Query parameters
 * @returns {Promise} Promise resolving to records
 */
export async function fetchRecords(params) {
  const cacheKey = JSON.stringify(params);

  // Check cache
  if (cache.has(cacheKey)) {
    const cached = cache.get(cacheKey);
    const isExpired = Date.now() - cached.timestamp > CACHE_TTL;

    if (!isExpired) {
      return cached.data;
    }
  }

  // Check for in-flight request
  if (inFlightRequests.has(cacheKey)) {
    return inFlightRequests.get(cacheKey);
  }

  // Make new request
  const promise = getRecords(params)
    .then(data => {
      // Update cache
      cache.set(cacheKey, {
        data,
        timestamp: Date.now()
      });
      return data;
    })
    .finally(() => {
      // Clean up in-flight tracking
      inFlightRequests.delete(cacheKey);
    });

  // Track in-flight request
  inFlightRequests.set(cacheKey, promise);

  return promise;
}

/**
 * Update a record and invalidate cache
 * @param {string} recordId - Record ID
 * @param {Object} fields - Fields to update
 * @returns {Promise} Promise resolving when update completes
 */
export async function saveRecord(recordId, fields) {
  const result = await updateRecord({ recordId, fields });

  // Invalidate cache entries that might be affected
  invalidateCache();

  return result;
}

/**
 * Invalidate all cache entries
 */
export function invalidateCache() {
  cache.clear();
}

/**
 * Invalidate specific cache entry
 * @param {Object} params - Parameters matching the cache key
 */
export function invalidateCacheEntry(params) {
  const cacheKey = JSON.stringify(params);
  cache.delete(cacheKey);
}
```

#### Component Using Service

```javascript
import { LightningElement } from 'lwc';
import { fetchRecords, saveRecord } from 'c/dataService';

export default class ServiceConsumer extends LightningElement {
  records = [];
  isLoading = false;
  error;

  async connectedCallback() {
    await this.loadRecords();
  }

  async loadRecords() {
    this.isLoading = true;
    this.error = undefined;

    try {
      // Use shared service
      this.records = await fetchRecords({
        objectType: 'Account',
        filter: 'Active',
        limit: 50
      });
    } catch (error) {
      this.error = error;
    } finally {
      this.isLoading = false;
    }
  }

  async handleSave(event) {
    const { recordId, fields } = event.detail;

    try {
      await saveRecord(recordId, fields);

      // Service invalidates cache automatically
      // Reload to get fresh data
      await this.loadRecords();

    } catch (error) {
      this.error = error;
    }
  }
}
```

### 6. State Machine Pattern

Implement state machines for complex state transitions.

```javascript
import { LightningElement } from 'lwc';

const STATES = {
  IDLE: 'idle',
  LOADING: 'loading',
  SUCCESS: 'success',
  ERROR: 'error',
  EDITING: 'editing',
  SAVING: 'saving'
};

const TRANSITIONS = {
  [STATES.IDLE]: [STATES.LOADING, STATES.EDITING],
  [STATES.LOADING]: [STATES.SUCCESS, STATES.ERROR],
  [STATES.SUCCESS]: [STATES.EDITING, STATES.LOADING],
  [STATES.ERROR]: [STATES.LOADING, STATES.IDLE],
  [STATES.EDITING]: [STATES.SAVING, STATES.SUCCESS],
  [STATES.SAVING]: [STATES.SUCCESS, STATES.ERROR]
};

export default class StateMachineComponent extends LightningElement {
  currentState = STATES.IDLE;

  get isLoading() {
    return this.currentState === STATES.LOADING;
  }

  get isEditing() {
    return this.currentState === STATES.EDITING;
  }

  get hasError() {
    return this.currentState === STATES.ERROR;
  }

  get canEdit() {
    return this.currentState === STATES.SUCCESS;
  }

  transition(newState) {
    const validTransitions = TRANSITIONS[this.currentState];

    if (!validTransitions.includes(newState)) {
      console.error(`Invalid transition from ${this.currentState} to ${newState}`);
      return false;
    }

    this.currentState = newState;
    return true;
  }

  async loadData() {
    if (!this.transition(STATES.LOADING)) return;

    try {
      const data = await fetchRecords();
      this.data = data;
      this.transition(STATES.SUCCESS);
    } catch (error) {
      this.error = error;
      this.transition(STATES.ERROR);
    }
  }

  handleEdit() {
    this.transition(STATES.EDITING);
  }

  async handleSave() {
    if (!this.transition(STATES.SAVING)) return;

    try {
      await saveRecord(this.data);
      this.transition(STATES.SUCCESS);
    } catch (error) {
      this.error = error;
      this.transition(STATES.ERROR);
    }
  }
}
```

## Best Practices

### 1. Keep State Minimal

Only store what's necessary. Derive other values using getters.

```javascript
// BAD - Redundant state
export default class RedundantState extends LightningElement {
  firstName = '';
  lastName = '';
  fullName = ''; // Redundant

  handleFirstNameChange(event) {
    this.firstName = event.target.value;
    this.fullName = `${this.firstName} ${this.lastName}`; // Manual sync
  }
}

// GOOD - Computed state
export default class ComputedState extends LightningElement {
  firstName = '';
  lastName = '';

  get fullName() {
    return `${this.firstName} ${this.lastName}`.trim();
  }

  handleFirstNameChange(event) {
    this.firstName = event.target.value;
    // fullName automatically updates
  }
}
```

### 2. Use Immutable Updates

Always create new objects/arrays instead of mutating.

```javascript
// BAD - Mutation
this.items.push(newItem);
this.settings.theme = 'dark';

// GOOD - Immutable
this.items = [...this.items, newItem];
this.settings = { ...this.settings, theme: 'dark' };
```

### 3. Clean Up Subscriptions

Always unsubscribe in `disconnectedCallback`.

```javascript
connectedCallback() {
  this.subscription = subscribe('event', this.handleEvent);
}

disconnectedCallback() {
  if (this.subscription) {
    this.subscription.unsubscribe();
  }
}
```

### 4. Document State Shape

Use JSDoc to document state structure.

```javascript
/**
 * @typedef {Object} FilterState
 * @property {string} status - Filter by status (all, active, inactive)
 * @property {string} category - Filter by category
 * @property {string} searchTerm - Search term for filtering
 * @property {string} sortBy - Field to sort by
 * @property {string} sortDirection - Sort direction (asc, desc)
 */

export default class Component extends LightningElement {
  /** @type {FilterState} */
  filterState = {
    status: 'all',
    category: 'all',
    searchTerm: '',
    sortBy: 'name',
    sortDirection: 'asc'
  };
}
```

### 5. Validate State Transitions

Ensure state changes are valid.

```javascript
setStatus(newStatus) {
  const validStatuses = ['pending', 'active', 'completed', 'cancelled'];

  if (!validStatuses.includes(newStatus)) {
    console.error('Invalid status:', newStatus);
    return;
  }

  this.status = newStatus;
}
```

## Anti-Patterns to Avoid

### 1. Prop Drilling

Passing props through many levels of components.

```javascript
// BAD - Deep prop drilling
<c-level-1 data={data}>
  <c-level-2 data={data}>
    <c-level-3 data={data}>
      <c-level-4 data={data}></c-level-4>
    </c-level-3>
  </c-level-2>
</c-level-1>

// GOOD - Use LMS or context for deep hierarchies
// level-4 subscribes to LMS directly
```

### 2. Shared Mutable State

Sharing mutable objects between components.

```javascript
// BAD - Shared reference
const sharedData = { count: 0 };
// Both components mutate the same object

// GOOD - Each component owns its state
// Communicate via events or messages
```

### 3. Over-reliance on Global State

Using pub-sub for everything instead of component props.

```javascript
// BAD - Everything via pub-sub
publish('colorChanged', color);
publish('sizeChanged', size);
publish('nameChanged', name);

// GOOD - Use props for parent-child relationships
<c-child color={color} size={size} name={name}></c-child>
```

## Additional Resources

- [Lightning Message Service Guide](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.use_message_channel)
- [LWC Reactivity Guide](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.create_components_reactivity)
- [Event Communication](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.events)
