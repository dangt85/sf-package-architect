/**
 * Presentational Component: Account Card
 *
 * Responsibilities:
 * - Render account data received via @api properties
 * - Dispatch events for user interactions
 * - NO direct Salesforce data access
 * - NO business logic
 * - Highly reusable across different contexts
 *
 * This is a presentational component following the Container/Presentational pattern.
 * It should be stateless, focusing solely on presentation and user interaction.
 */
import { LightningElement, api } from 'lwc';

export default class AccountCard extends LightningElement {
  /**
   * Account data to display
   * @type {Object}
   * @property {string} Id - Account ID
   * @property {string} Name - Account name
   * @property {string} displayRevenue - Formatted revenue
   * @property {string} statusClass - CSS class for status badge
   * @property {boolean} hasContacts - Whether account has contacts
   */
  @api account;

  /**
   * Account summary statistics
   * @type {Object}
   * @property {number} totalOpportunities - Total opportunity count
   * @property {number} openOpportunities - Open opportunity count
   * @property {number} totalValue - Total opportunity value
   * @property {number} winRate - Win rate percentage
   */
  @api summary;

  /**
   * Whether the card is in edit mode
   * @type {boolean}
   */
  isEditing = false;

  /**
   * Selected status value during editing
   * @type {string}
   */
  selectedStatus = '';

  /**
   * Status options for picklist
   */
  get statusOptions() {
    return [
      { label: 'Active', value: 'Active' },
      { label: 'Inactive', value: 'Inactive' },
      { label: 'Pending', value: 'Pending' }
    ];
  }

  /**
   * Computed property: whether account data is available
   */
  get hasAccount() {
    return this.account != null;
  }

  /**
   * Computed property: account name for display
   */
  get accountName() {
    return this.account?.Name || 'Unknown Account';
  }

  /**
   * Computed property: formatted win rate
   */
  get formattedWinRate() {
    return this.summary?.winRate != null
      ? `${this.summary.winRate}%`
      : 'N/A';
  }

  /**
   * Computed property: status badge CSS classes
   */
  get statusBadgeClass() {
    return `slds-badge ${this.account?.statusClass || 'slds-badge'}`;
  }

  /**
   * Computed property: whether summary data is available
   */
  get hasSummary() {
    return this.summary != null;
  }

  /**
   * Handle edit button click
   * Enter edit mode and initialize selected status
   */
  handleEdit() {
    this.isEditing = true;
    this.selectedStatus = this.account?.Status__c || '';
  }

  /**
   * Handle cancel button click
   * Exit edit mode without saving
   */
  handleCancel() {
    this.isEditing = false;
    this.selectedStatus = '';
  }

  /**
   * Handle status change in picklist
   * @param {Event} event - Change event from lightning-combobox
   */
  handleStatusChange(event) {
    this.selectedStatus = event.detail.value;
  }

  /**
   * Handle save button click
   * Dispatch event to parent component for processing
   * Presentational component doesn't save directly
   */
  handleSave() {
    // Validate before dispatching
    if (!this.selectedStatus) {
      // Could dispatch validation error event
      return;
    }

    // Dispatch event for parent (container) to handle
    this.dispatchEvent(new CustomEvent('statusupdate', {
      detail: {
        status: this.selectedStatus,
        accountId: this.account?.Id
      },
      bubbles: true,
      composed: true
    }));

    // Exit edit mode
    this.isEditing = false;
  }

  /**
   * Handle account name click
   * Dispatch event for navigation (handled by container)
   */
  handleNameClick() {
    this.dispatchEvent(new CustomEvent('accountselected', {
      detail: {
        accountId: this.account?.Id
      },
      bubbles: true,
      composed: true
    }));
  }

  /**
   * Handle refresh button click
   * Dispatch event to request data refresh
   */
  handleRefresh() {
    this.dispatchEvent(new CustomEvent('refresh', {
      bubbles: true,
      composed: true
    }));
  }
}
