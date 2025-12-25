/**
 * Presentational Component Tests
 *
 * Test strategy for presentational components:
 * - Test rendering with various prop combinations
 * - Test event dispatching (no Apex mocking needed)
 * - Test user interactions
 * - Test conditional rendering
 * - Test accessibility attributes
 * - No wire adapter mocking required
 */
import { createElement } from 'lwc';
import AccountCard from 'c/accountCard';

// Mock data
const MOCK_ACCOUNT = {
  Id: '001xx000003DGPSAA4',
  Name: 'Acme Corporation',
  displayRevenue: '$5,000,000',
  Status__c: 'Active',
  statusClass: 'slds-badge_success',
  hasContacts: true
};

const MOCK_SUMMARY = {
  totalOpportunities: 10,
  openOpportunities: 5,
  totalValue: 1000000,
  winRate: 75
};

describe('c-account-card', () => {
  afterEach(() => {
    // Clean up DOM
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  describe('Rendering', () => {
    it('should render account name', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const nameButton = element.shadowRoot.querySelector('.slds-card__header-link');
      expect(nameButton).not.toBeNull();
      expect(nameButton.textContent).toBe('Acme Corporation');
    });

    it('should render status badge with correct class', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const badge = element.shadowRoot.querySelector('.slds-badge');
      expect(badge).not.toBeNull();
      expect(badge.className).toContain('slds-badge_success');
      expect(badge.textContent).toBe('Active');
    });

    it('should render annual revenue', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const revenue = element.shadowRoot.querySelector('.slds-text-heading_small');
      expect(revenue).not.toBeNull();
      expect(revenue.textContent).toBe('$5,000,000');
    });

    it('should render summary statistics when provided', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      element.summary = MOCK_SUMMARY;
      document.body.appendChild(element);

      const statBoxes = element.shadowRoot.querySelectorAll('.stat-box');
      expect(statBoxes.length).toBe(4);

      const statValues = element.shadowRoot.querySelectorAll('.stat-value');
      expect(statValues[0].textContent).toBe('10'); // totalOpportunities
      expect(statValues[1].textContent).toBe('5');  // openOpportunities
      expect(statValues[2].textContent).toBe('75%'); // winRate
    });

    it('should not render summary when not provided', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      // No summary provided
      document.body.appendChild(element);

      const statBoxes = element.shadowRoot.querySelectorAll('.stat-box');
      expect(statBoxes.length).toBe(0);
    });

    it('should show message when no account data', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      // No account provided
      document.body.appendChild(element);

      const message = element.shadowRoot.querySelector('.slds-text-color_weak');
      expect(message).not.toBeNull();
      expect(message.textContent).toBe('No account data available');
    });
  });

  describe('Edit Mode', () => {
    it('should enter edit mode when edit button clicked', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const editButton = element.shadowRoot.querySelector('lightning-button[label="Edit Status"]');
      expect(editButton).not.toBeNull();

      editButton.click();

      return Promise.resolve().then(() => {
        const combobox = element.shadowRoot.querySelector('lightning-combobox');
        expect(combobox).not.toBeNull();
        expect(combobox.value).toBe('Active');
      });
    });

    it('should exit edit mode when cancel button clicked', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      // Enter edit mode
      const editButton = element.shadowRoot.querySelector('lightning-button[label="Edit Status"]');
      editButton.click();

      return Promise.resolve().then(() => {
        // Click cancel
        const cancelButton = element.shadowRoot.querySelector('lightning-button[label="Cancel"]');
        cancelButton.click();

        return Promise.resolve().then(() => {
          // Should be back in display mode
          const combobox = element.shadowRoot.querySelector('lightning-combobox');
          expect(combobox).toBeNull();

          const editButtonAgain = element.shadowRoot.querySelector('lightning-button[label="Edit Status"]');
          expect(editButtonAgain).not.toBeNull();
        });
      });
    });

    it('should show save and cancel buttons in edit mode', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const editButton = element.shadowRoot.querySelector('lightning-button[label="Edit Status"]');
      editButton.click();

      return Promise.resolve().then(() => {
        const saveButton = element.shadowRoot.querySelector('lightning-button[label="Save"]');
        const cancelButton = element.shadowRoot.querySelector('lightning-button[label="Cancel"]');

        expect(saveButton).not.toBeNull();
        expect(cancelButton).not.toBeNull();
      });
    });
  });

  describe('Event Dispatching', () => {
    it('should dispatch statusupdate event when save clicked', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;

      const handler = jest.fn();
      element.addEventListener('statusupdate', handler);

      document.body.appendChild(element);

      // Enter edit mode
      const editButton = element.shadowRoot.querySelector('lightning-button[label="Edit Status"]');
      editButton.click();

      return Promise.resolve().then(() => {
        // Change status
        const combobox = element.shadowRoot.querySelector('lightning-combobox');
        combobox.dispatchEvent(new CustomEvent('change', {
          detail: { value: 'Inactive' }
        }));

        return Promise.resolve().then(() => {
          // Click save
          const saveButton = element.shadowRoot.querySelector('lightning-button[label="Save"]');
          saveButton.click();

          expect(handler).toHaveBeenCalledTimes(1);
          expect(handler.mock.calls[0][0].detail).toEqual({
            status: 'Inactive',
            accountId: '001xx000003DGPSAA4'
          });
          expect(handler.mock.calls[0][0].bubbles).toBe(true);
          expect(handler.mock.calls[0][0].composed).toBe(true);
        });
      });
    });

    it('should dispatch accountselected event when name clicked', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;

      const handler = jest.fn();
      element.addEventListener('accountselected', handler);

      document.body.appendChild(element);

      const nameButton = element.shadowRoot.querySelector('.slds-card__header-link');
      nameButton.click();

      expect(handler).toHaveBeenCalledTimes(1);
      expect(handler.mock.calls[0][0].detail).toEqual({
        accountId: '001xx000003DGPSAA4'
      });
    });

    it('should dispatch refresh event when refresh button clicked', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;

      const handler = jest.fn();
      element.addEventListener('refresh', handler);

      document.body.appendChild(element);

      const refreshButton = element.shadowRoot.querySelector('lightning-button-icon[icon-name="utility:refresh"]');
      refreshButton.click();

      expect(handler).toHaveBeenCalledTimes(1);
      expect(handler.mock.calls[0][0].bubbles).toBe(true);
    });

    it('should not dispatch statusupdate when status is empty', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = { ...MOCK_ACCOUNT, Status__c: '' };

      const handler = jest.fn();
      element.addEventListener('statusupdate', handler);

      document.body.appendChild(element);

      // Enter edit mode
      const editButton = element.shadowRoot.querySelector('lightning-button[label="Edit Status"]');
      editButton.click();

      return Promise.resolve().then(() => {
        // Click save without selecting a status
        const saveButton = element.shadowRoot.querySelector('lightning-button[label="Save"]');
        saveButton.click();

        // Should not dispatch event
        expect(handler).not.toHaveBeenCalled();
      });
    });
  });

  describe('Accessibility', () => {
    it('should have proper aria-label on account name button', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const nameButton = element.shadowRoot.querySelector('.slds-card__header-link');
      expect(nameButton.getAttribute('aria-label')).toBe('Acme Corporation');
    });

    it('should have alternative text on icons', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const accountIcon = element.shadowRoot.querySelector('lightning-icon[icon-name="standard:account"]');
      expect(accountIcon.alternativeText).toBe('Account');

      const refreshIcon = element.shadowRoot.querySelector('lightning-button-icon[icon-name="utility:refresh"]');
      expect(refreshIcon.alternativeText).toBe('Refresh');
    });

    it('should mark status combobox as required in edit mode', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      document.body.appendChild(element);

      const editButton = element.shadowRoot.querySelector('lightning-button[label="Edit Status"]');
      editButton.click();

      return Promise.resolve().then(() => {
        const combobox = element.shadowRoot.querySelector('lightning-combobox');
        expect(combobox.required).toBe(true);
      });
    });
  });

  describe('Edge Cases', () => {
    it('should handle account with null values gracefully', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = {
        Id: '001xx000003DGPSAA4',
        Name: null,
        displayRevenue: null,
        Status__c: null
      };
      document.body.appendChild(element);

      const nameButton = element.shadowRoot.querySelector('.slds-card__header-link');
      expect(nameButton.textContent).toBe('Unknown Account');
    });

    it('should show N/A for win rate when summary is incomplete', () => {
      const element = createElement('c-account-card', {
        is: AccountCard
      });
      element.account = MOCK_ACCOUNT;
      element.summary = {
        totalOpportunities: 10,
        openOpportunities: 5,
        totalValue: 1000000
        // winRate not provided
      };
      document.body.appendChild(element);

      const statValues = element.shadowRoot.querySelectorAll('.stat-value');
      expect(statValues[2].textContent).toBe('N/A');
    });
  });
});
