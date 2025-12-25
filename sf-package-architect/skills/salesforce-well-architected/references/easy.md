# Easy Pillar - Detailed Guidance

## Overview

The Easy pillar focuses on creating intuitive, accessible, and performant user experiences. This reference provides comprehensive UX patterns, accessibility guidelines, and performance optimization techniques for Salesforce managed packages.

## Lightning Design System (SLDS) Compliance

### Why SLDS Matters

Using SLDS ensures:
- Consistent UX with Salesforce platform
- Automatic responsive design
- Accessibility built-in
- Reduced custom CSS maintenance
- Faster development

### SLDS Component Usage

**Use SLDS utility classes:**
```html
<!-- ✅ Good - Uses SLDS -->
<div class="slds-box slds-theme_default">
    <h2 class="slds-text-heading_medium">Title</h2>
    <p class="slds-text-body_regular">Content</p>
</div>

<!-- ❌ Bad - Custom styling -->
<div style="padding: 1rem; background: white; border-radius: 4px;">
    <h2 style="font-size: 1.25rem;">Title</h2>
    <p>Content</p>
</div>
```

**Use Lightning Base Components:**
```html
<!-- ✅ Good - Lightning base component -->
<lightning-button
    label="Save"
    variant="brand"
    onclick={handleSave}>
</lightning-button>

<!-- ❌ Bad - Custom button -->
<button class="custom-button" onclick={handleSave}>Save</button>
```

## Accessibility (WCAG 2.1 AA)

### Keyboard Navigation

**All interactive elements must be keyboard accessible:**

```html
<!-- ✅ Good - Keyboard accessible -->
<div
    role="button"
    tabindex="0"
    onclick={handleClick}
    onkeypress={handleKeyPress}
    aria-label="Close dialog">
    ×
</div>

<!-- ❌ Bad - Not keyboard accessible -->
<div onclick={handleClick}>×</div>
```

**Handle keyboard events:**
```javascript
handleKeyPress(event) {
    // Enter or Space triggers action
    if (event.keyCode === 13 || event.keyCode === 32) {
        this.handleClick();
    }
}
```

### Screen Reader Support

**Use ARIA labels:**
```html
<!-- Form inputs -->
<lightning-input
    label="Account Name"
    value={accountName}
    required
    aria-describedby="account-help">
</lightning-input>
<div id="account-help" class="slds-form-element__help">
    Enter the official account name
</div>

<!-- Icon buttons -->
<lightning-button-icon
    icon-name="utility:close"
    alternative-text="Close"
    onclick={handleClose}>
</lightning-button-icon>

<!-- Custom content -->
<div role="alert" aria-live="polite">
    {statusMessage}
</div>
```

### Color Contrast

**Ensure 4.5:1 contrast ratio for text:**

```css
/* ✅ Good - High contrast */
.slds-text-color_default /* Uses SLDS color tokens */

/* ❌ Bad - Low contrast */
.custom-text {
    color: #999999; /* Too light on white background */
}
```

### Focus Management

**Manage focus in modals and dynamic content:**

```javascript
// In modal component
renderedCallback() {
    if (this.isOpen && !this.focusSet) {
        const firstFocusable = this.template.querySelector('button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])');
        if (firstFocusable) {
            firstFocusable.focus();
            this.focusSet = true;
        }
    }
}
```

## Performance Optimization

### Page Load Time <3 Seconds

**Optimize component rendering:**

```javascript
// ✅ Good - Conditional rendering
<template>
    <template if:true={hasData}>
        <c-data-table data={records}></c-data-table>
    </template>
    <template if:false={hasData}>
        <lightning-spinner></lightning-spinner>
    </template>
</template>

// ✅ Good - Lazy loading
import { loadScript } from 'lightning/platformResourceLoader';

async connectedCallback() {
    await loadScript(this, HEAVY_LIBRARY);
}
```

**Minimize apex calls:**
```javascript
// ✅ Good - Single apex call
@wire(getAccountData, { accountId: '$recordId' })
wiredAccount({ error, data }) {
    // Process all data in one call
}

// ❌ Bad - Multiple apex calls
@wire(getAccount, { accountId: '$recordId' })
wiredAccount() { }

@wire(getContacts, { accountId: '$recordId' })
wiredContacts() { }

@wire(getOpportunities, { accountId: '$recordId' })
wiredOpportunities() { }
```

### LWC Performance Patterns

**Use track and api decorators appropriately:**
```javascript
import { LightningElement, track, api } from 'lwc';

export class PerformantComponent extends LightningElement {
    @api recordId; // Public property
    @track privateState = {}; // Tracked for reactivity

    // ✅ Good - Use getters for computed values
    get displayName() {
        return `${this.firstName} ${this.lastName}`;
    }

    // ❌ Bad - Recompute in template
    // Use {firstName + ' ' + lastName} in template
}
```

**Memoization for expensive calculations:**
```javascript
import { LightningElement, wire } from 'lwc';

export class OptimizedComponent extends LightningElement {
    _cachedResult;
    _lastInput;

    get expensiveCalculation() {
        if (this.input !== this._lastInput) {
            this._cachedResult = this.computeExpensiveValue(this.input);
            this._lastInput = this.input;
        }
        return this._cachedResult;
    }
}
```

## User Experience Patterns

### Progressive Disclosure

**Show information progressively:**
```html
<template>
    <!-- Summary view -->
    <lightning-card title="Account Summary">
        <p>{accountName}</p>
        <p>{industry}</p>
        <lightning-button label="Show Details" onclick={toggleDetails}></lightning-button>
    </lightning-card>

    <!-- Detailed view (conditionally shown) -->
    <template if:true={showDetails}>
        <lightning-card title="Full Account Details">
            <!-- Comprehensive details -->
        </lightning-card>
    </template>
</template>
```

### Error Handling with User-Friendly Messages

**Provide actionable error messages:**
```javascript
// ❌ Bad - Technical error
throw new Error('DML Exception: FIELD_CUSTOM_VALIDATION_EXCEPTION');

// ✅ Good - User-friendly error
throw new AuraHandledException(
    'Unable to save account. Please ensure all required fields are filled and try again.'
);
```

**Display errors in UI:**
```javascript
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

handleError(error) {
    this.dispatchEvent(
        new ShowToastEvent({
            title: 'Error',
            message: error.body.message,
            variant: 'error',
            mode: 'sticky'
        })
    );
}
```

### Loading States

**Show progress for async operations:**
```html
<template>
    <lightning-card>
        <template if:true={isLoading}>
            <lightning-spinner
                alternative-text="Loading..."
                size="medium">
            </lightning-spinner>
        </template>

        <template if:false={isLoading}>
            <!-- Content -->
        </template>
    </lightning-card>
</template>
```

### Confirmation Dialogs

**Confirm destructive actions:**
```javascript
async handleDelete() {
    const result = await LightningConfirm.open({
        message: 'Are you sure you want to delete this account?',
        variant: 'headerless',
        label: 'Delete Account',
    });

    if (result) {
        // Proceed with deletion
    }
}
```

## Mobile Responsive Design

### Responsive Grid Layouts

**Use SLDS grid:**
```html
<div class="slds-grid slds-wrap">
    <div class="slds-col slds-size_1-of-1 slds-medium-size_1-of-2 slds-large-size_1-of-3">
        <!-- Item 1 -->
    </div>
    <div class="slds-col slds-size_1-of-1 slds-medium-size_1-of-2 slds-large-size_1-of-3">
        <!-- Item 2 -->
    </div>
    <div class="slds-col slds-size_1-of-1 slds-medium-size_1-of-2 slds-large-size_1-of-3">
        <!-- Item 3 -->
    </div>
</div>
```

### Mobile-First Media Queries

**Design for mobile, enhance for desktop:**
```css
/* Mobile first (no media query needed) */
.component {
    font-size: 14px;
    padding: 8px;
}

/* Tablet and up */
@media (min-width: 768px) {
    .component {
        font-size: 16px;
        padding: 16px;
    }
}

/* Desktop */
@media (min-width: 1024px) {
    .component {
        font-size: 18px;
        padding: 24px;
    }
}
```

## Checklist for Easy Pillar

**SLDS Compliance:**
- [ ] All components use SLDS classes
- [ ] Lightning base components used where possible
- [ ] Minimal custom CSS
- [ ] Follows SLDS design tokens

**Accessibility:**
- [ ] Keyboard navigation works for all interactions
- [ ] ARIA labels on all interactive elements
- [ ] Color contrast meets WCAG 2.1 AA (4.5:1)
- [ ] Focus indicators visible
- [ ] Screen reader tested

**Performance:**
- [ ] Page load <3 seconds
- [ ] Minimal Apex calls
- [ ] Lazy loading for heavy components
- [ ] Computed properties cached
- [ ] No unnecessary re-renders

**UX:**
- [ ] Error messages are user-friendly
- [ ] Loading states shown
- [ ] Confirmations for destructive actions
- [ ] Progressive disclosure
- [ ] Contextual help available

**Mobile:**
- [ ] Responsive layouts
- [ ] Touch-friendly tap targets (44x44px minimum)
- [ ] Mobile tested on actual devices

## Additional Resources

- [Lightning Design System](https://www.lightningdesignsystem.com/)
- [WCAG 2.1 Guidelines](https://www.w3.org/WAI/WCAG21/quickref/)
- [LWC Performance Best Practices](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.create_components_performance)
