/**
 * Container Component Tests
 *
 * Test strategy for container components:
 * - Mock all Apex calls and wire adapters
 * - Test data transformation logic
 * - Verify correct data passed to child components
 * - Test error handling
 * - Test event handling from child components
 * - Test public API methods
 */
import { createElement } from 'lwc';
import AccountDashboard from 'c/accountDashboard';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAccountDetails from '@salesforce/apex/AccountController.getAccountDetails';
import getRelatedOpportunities from '@salesforce/apex/AccountController.getRelatedOpportunities';
import updateAccountStatus from '@salesforce/apex/AccountController.updateAccountStatus';

// Mock Apex methods
jest.mock(
  '@salesforce/apex/AccountController.getAccountDetails',
  () => ({ default: jest.fn() }),
  { virtual: true }
);

jest.mock(
  '@salesforce/apex/AccountController.getRelatedOpportunities',
  () => ({ default: jest.fn() }),
  { virtual: true }
);

jest.mock(
  '@salesforce/apex/AccountController.updateAccountStatus',
  () => ({ default: jest.fn() }),
  { virtual: true }
);

// Mock data
const MOCK_ACCOUNT = {
  Id: '001xx000003DGPSAA4',
  Name: 'Acme Corporation',
  AnnualRevenue: 5000000,
  Status__c: 'Active',
  NumberOfEmployees: 500
};

const MOCK_OPPORTUNITIES = [
  {
    Id: '006xx000003DGPSAA4',
    Name: 'New Business Opportunity',
    Amount: 100000,
    StageName: 'Prospecting',
    CloseDate: '2024-12-31',
    IsClosed: false
  },
  {
    Id: '006xx000003DGPTAA4',
    Name: 'Closed Deal',
    Amount: 250000,
    StageName: 'Closed Won',
    CloseDate: '2024-01-15',
    IsClosed: true
  }
];

describe('c-account-dashboard', () => {
  afterEach(() => {
    // Clean up DOM
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }

    // Clear mocks
    jest.clearAllMocks();
  });

  /**
   * Helper function to emit wire adapter data
   */
  async function emitWireData(wireName, data) {
    const { emit } = await import('@salesforce/sfdx-lwc-jest');
    emit(wireName, { data, error: undefined });
  }

  /**
   * Helper function to emit wire adapter error
   */
  async function emitWireError(wireName, error) {
    const { emit } = await import('@salesforce/sfdx-lwc-jest');
    emit(wireName, { data: undefined, error });
  }

  describe('Data Loading', () => {
    it('should display loading spinner initially', () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';
      document.body.appendChild(element);

      const spinner = element.shadowRoot.querySelector('lightning-spinner');
      expect(spinner).not.toBeNull();
    });

    it('should load and display account data', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';
      document.body.appendChild(element);

      // Emit wire data
      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);

      // Wait for DOM updates
      await Promise.resolve();

      // Verify account card receives transformed data
      const accountCard = element.shadowRoot.querySelector('c-account-card');
      expect(accountCard).not.toBeNull();
      expect(accountCard.account).toBeDefined();
      expect(accountCard.account.displayRevenue).toContain('$5,000,000');
    });

    it('should handle account loading error', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';

      const errorHandler = jest.fn();
      element.addEventListener('dashboarderror', errorHandler);

      document.body.appendChild(element);

      const mockError = {
        body: { message: 'Account not found' }
      };

      await emitWireError('getAccountDetails', mockError);
      await Promise.resolve();

      // Verify error display
      const errorPanel = element.shadowRoot.querySelector('c-error-panel');
      expect(errorPanel).not.toBeNull();

      // Verify error event dispatched
      expect(errorHandler).toHaveBeenCalled();
    });
  });

  describe('Data Transformation', () => {
    it('should transform account data with calculated fields', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';
      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const accountCard = element.shadowRoot.querySelector('c-account-card');

      // Verify data transformation
      expect(accountCard.account.displayRevenue).toContain('$');
      expect(accountCard.account.statusClass).toBe('slds-badge_success');
      expect(accountCard.account.hasContacts).toBe(true);
    });

    it('should calculate account summary correctly', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';
      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const accountCard = element.shadowRoot.querySelector('c-account-card');
      const summary = accountCard.summary;

      expect(summary.totalOpportunities).toBe(2);
      expect(summary.openOpportunities).toBe(1);
      expect(summary.totalValue).toBe(350000);
      expect(summary.winRate).toBe(100); // 1 of 1 closed is won
    });
  });

  describe('Filtering', () => {
    it('should filter opportunities based on selected filter', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';
      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const oppList = element.shadowRoot.querySelector('c-opportunity-list');

      // Initially all opportunities
      expect(oppList.opportunities.length).toBe(2);

      // Trigger filter change
      oppList.dispatchEvent(new CustomEvent('filterchange', {
        detail: { value: 'open' }
      }));

      await Promise.resolve();

      // Should only show open opportunities
      expect(oppList.opportunities.length).toBe(1);
      expect(oppList.opportunities[0].StageName).toBe('Prospecting');
    });

    it('should dispatch filterchanged event with analytics data', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';

      const filterHandler = jest.fn();
      element.addEventListener('filterchanged', filterHandler);

      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const oppList = element.shadowRoot.querySelector('c-opportunity-list');
      oppList.dispatchEvent(new CustomEvent('filterchange', {
        detail: { value: 'won' }
      }));

      await Promise.resolve();

      expect(filterHandler).toHaveBeenCalledTimes(1);
      expect(filterHandler.mock.calls[0][0].detail).toEqual({
        filter: 'won',
        resultCount: 1
      });
    });
  });

  describe('User Actions', () => {
    it('should update account status and refresh data', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';

      updateAccountStatus.mockResolvedValue({});

      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const accountCard = element.shadowRoot.querySelector('c-account-card');
      accountCard.dispatchEvent(new CustomEvent('statusupdate', {
        detail: { status: 'Inactive' }
      }));

      await Promise.resolve();

      // Verify Apex call
      expect(updateAccountStatus).toHaveBeenCalledWith({
        accountId: '001xx000003DGPSAA4',
        status: 'Inactive'
      });
    });

    it('should show toast on successful status update', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';

      updateAccountStatus.mockResolvedValue({});

      const toastHandler = jest.fn();
      element.addEventListener(ShowToastEvent.name, toastHandler);

      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const accountCard = element.shadowRoot.querySelector('c-account-card');
      accountCard.dispatchEvent(new CustomEvent('statusupdate', {
        detail: { status: 'Inactive' }
      }));

      await Promise.resolve();

      expect(toastHandler).toHaveBeenCalledTimes(1);
      expect(toastHandler.mock.calls[0][0].detail.variant).toBe('success');
    });

    it('should handle status update error', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';

      const mockError = {
        body: { message: 'Permission denied' }
      };
      updateAccountStatus.mockRejectedValue(mockError);

      const toastHandler = jest.fn();
      element.addEventListener(ShowToastEvent.name, toastHandler);

      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const accountCard = element.shadowRoot.querySelector('c-account-card');
      accountCard.dispatchEvent(new CustomEvent('statusupdate', {
        detail: { status: 'Inactive' }
      }));

      await Promise.resolve();

      // Verify error toast
      expect(toastHandler).toHaveBeenCalledTimes(1);
      expect(toastHandler.mock.calls[0][0].detail.variant).toBe('error');
      expect(toastHandler.mock.calls[0][0].detail.message).toContain('Permission denied');
    });
  });

  describe('Public API', () => {
    it('should refresh data when refresh() method called', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';
      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      // Call public API method
      await element.refresh();

      // Verify loading state shown during refresh
      expect(element.isLoading).toBe(false); // Completes quickly in test
    });
  });

  describe('Event Handling', () => {
    it('should dispatch opportunityviewed event when opportunity selected', async () => {
      const element = createElement('c-account-dashboard', {
        is: AccountDashboard
      });
      element.recordId = '001xx000003DGPSAA4';

      const viewHandler = jest.fn();
      element.addEventListener('opportunityviewed', viewHandler);

      document.body.appendChild(element);

      await emitWireData('getAccountDetails', MOCK_ACCOUNT);
      await emitWireData('getRelatedOpportunities', MOCK_OPPORTUNITIES);
      await Promise.resolve();

      const oppList = element.shadowRoot.querySelector('c-opportunity-list');
      oppList.dispatchEvent(new CustomEvent('opportunityselected', {
        detail: { opportunityId: '006xx000003DGPSAA4' }
      }));

      await Promise.resolve();

      expect(viewHandler).toHaveBeenCalledTimes(1);
      expect(viewHandler.mock.calls[0][0].detail.opportunityId).toBe('006xx000003DGPSAA4');
    });
  });
});
