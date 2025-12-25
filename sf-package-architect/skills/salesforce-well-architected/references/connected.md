# Connected Pillar - Detailed Guidance

## Overview

The Connected pillar enables seamless integrations with external systems and Salesforce ecosystem components. This reference provides comprehensive patterns for API design, authentication, event-driven architecture, and integration monitoring.

## REST API Design

### Expose APIs for External Systems

```apex
@RestResource(urlMapping='/api/accounts/*')
global with sharing class AccountAPI {
    @HttpGet
    global static AccountResponse getAccount() {
        RestRequest req = RestContext.request;
        String accountId = req.requestURI.substring(
            req.requestURI.lastIndexOf('/') + 1
        );

        Account acc = [
            SELECT Id, Name, Industry, BillingCity
            FROM Account
            WHERE Id = :accountId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        return new AccountResponse(acc);
    }

    @HttpPost
    global static AccountResponse createAccount(AccountRequest request) {
        Account acc = new Account(
            Name = request.name,
            Industry = request.industry
        );

        insert acc;

        return new AccountResponse(acc);
    }

    @HttpPatch
    global static AccountResponse updateAccount(AccountRequest request) {
        RestRequest req = RestContext.request;
        String accountId = req.requestURI.substring(
            req.requestURI.lastIndexOf('/') + 1
        );

        Account acc = [SELECT Id FROM Account WHERE Id = :accountId];
        acc.Name = request.name;
        acc.Industry = request.industry;

        update acc;

        return new AccountResponse(acc);
    }

    global class AccountRequest {
        global String name;
        global String industry;
    }

    global class AccountResponse {
        global String id;
        global String name;
        global String industry;

        global AccountResponse(Account acc) {
            this.id = acc.Id;
            this.name = acc.Name;
            this.industry = acc.Industry;
        }
    }
}
```

### API Versioning

**URL-based versioning:**
```apex
@RestResource(urlMapping='/api/v1/accounts/*')
global class AccountAPIV1 { }

@RestResource(urlMapping='/api/v2/accounts/*')
global class AccountAPIV2 {
    // New features, breaking changes
}
```

## Authentication

### Named Credentials

**Configure external system authentication:**

```apex
public class ExternalAPIService {
    public static String makeAuthenticatedCallout() {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:MyNamedCredential/api/data');
        req.setMethod('GET');

        Http http = new Http();
        HttpResponse res = http.send(req);

        return res.getBody();
    }
}
```

**Benefits:**
- Centralized credential management
- No hardcoded credentials in code
- Supports OAuth, JWT, and basic auth
- Per-user authentication options

### OAuth 2.0

**Connected App for API access:**

```apex
public class OAuthService {
    public static String getAccessToken() {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://login.salesforce.com/services/oauth2/token');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');

        String body = 'grant_type=client_credentials' +
                     '&client_id=' + getClientId() +
                     '&client_secret=' + getClientSecret();
        req.setBody(body);

        Http http = new Http();
        HttpResponse res = http.send(req);

        Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        return (String) result.get('access_token');
    }

    private static String getClientId() {
        OAuth_Config__mdt config = [
            SELECT Client_Id__c
            FROM OAuth_Config__mdt
            WHERE DeveloperName = 'Production'
            LIMIT 1
        ];
        return config.Client_Id__c;
    }
}
```

## Event-Driven Architecture

### Platform Events

**Publish events:**
```apex
public class OrderEventPublisher {
    public static void publishOrderPlaced(Id orderId, Decimal amount) {
        Order_Placed__e event = new Order_Placed__e(
            Order_Id__c = orderId,
            Amount__c = amount,
            Timestamp__c = System.now()
        );

        Database.SaveResult result = EventBus.publish(event);

        if (!result.isSuccess()) {
            for (Database.Error err : result.getErrors()) {
                System.debug('Error publishing event: ' + err.getMessage());
            }
        }
    }
}
```

**Subscribe to events (Trigger):**
```apex
trigger OrderPlacedSubscriber on Order_Placed__e (after insert) {
    for (Order_Placed__e event : Trigger.new) {
        // Process asynchronously
        System.enqueueJob(new ProcessOrder(event.Order_Id__c));
    }
}
```

**Subscribe to events (Empowerment API from LWC):**
```javascript
import { LightningElement } from 'lwc';
import { subscribe } from 'lightning/empApi';

export default class OrderMonitor extends LightningElement {
    subscription = {};
    channelName = '/event/Order_Placed__e';

    connectedCallback() {
        this.handleSubscribe();
    }

    handleSubscribe() {
        const messageCallback = (response) => {
            console.log('Order placed: ', response.data.payload);
            // Update UI
        };

        subscribe(this.channelName, -1, messageCallback).then((response) => {
            this.subscription = response;
        });
    }
}
```

### Change Data Capture

**Subscribe to object changes:**
```apex
trigger AccountChangeSubscriber on AccountChangeEvent (after insert) {
    for (AccountChangeEvent event : Trigger.new) {
        if (event.ChangeEventHeader.changeType == 'UPDATE') {
            // Sync to external system
            syncAccountToExternal(event.ChangeEventHeader.recordIds[0]);
        }
    }
}
```

## Integration Patterns

### Retry Logic

**Handle transient failures:**
```apex
public class ResilientCalloutService {
    private static final Integer MAX_RETRIES = 3;
    private static final Integer RETRY_DELAY = 1000; // ms

    public static String makeCalloutWithRetry(String endpoint) {
        Integer attempt = 0;
        String lastError;

        while (attempt < MAX_RETRIES) {
            try {
                return makeCallout(endpoint);
            } catch (Exception e) {
                lastError = e.getMessage();
                attempt++;

                if (attempt < MAX_RETRIES) {
                    // Exponential backoff
                    Long delay = RETRY_DELAY * Math.pow(2, attempt - 1).longValue();
                    System.debug('Retry attempt ' + attempt + ' after ' + delay + 'ms');
                    // Note: Actual delay not possible in Apex, use Queueable chaining
                }
            }
        }

        throw new CalloutException('Failed after ' + MAX_RETRIES + ' attempts: ' + lastError);
    }

    private static String makeCallout(String endpoint) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('GET');

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() != 200) {
            throw new CalloutException('HTTP ' + res.getStatusCode());
        }

        return res.getBody();
    }
}
```

### Circuit Breaker

**Prevent cascading failures:**
```apex
public class CircuitBreaker {
    private static Map<String, CircuitState> circuits = new Map<String, CircuitState>();

    public static Boolean isOpen(String serviceName) {
        CircuitState state = getCircuitState(serviceName);
        return state.status == 'OPEN';
    }

    public static void recordSuccess(String serviceName) {
        CircuitState state = getCircuitState(serviceName);
        state.failureCount = 0;
        state.status = 'CLOSED';
        updateCircuitState(serviceName, state);
    }

    public static void recordFailure(String serviceName) {
        CircuitState state = getCircuitState(serviceName);
        state.failureCount++;

        if (state.failureCount >= 5) {
            state.status = 'OPEN';
            state.openedAt = System.now();
        }

        updateCircuitState(serviceName, state);
    }

    private class CircuitState {
        String status = 'CLOSED'; // CLOSED, OPEN, HALF_OPEN
        Integer failureCount = 0;
        DateTime openedAt;
    }
}

// Usage
if (CircuitBreaker.isOpen('ExternalService')) {
    throw new CalloutException('Circuit breaker is open');
}

try {
    String result = callExternalService();
    CircuitBreaker.recordSuccess('ExternalService');
} catch (Exception e) {
    CircuitBreaker.recordFailure('ExternalService');
    throw e;
}
```

## Integration Monitoring

### Error Logging

**Track integration failures:**
```apex
public class IntegrationLogger {
    public static void logCallout(String endpoint, HttpRequest req, HttpResponse res) {
        Integration_Log__c log = new Integration_Log__c(
            Endpoint__c = endpoint,
            Method__c = req.getMethod(),
            Request_Body__c = req.getBody(),
            Status_Code__c = res != null ? res.getStatusCode() : null,
            Response_Body__c = res != null ? res.getBody() : null,
            Timestamp__c = System.now(),
            Success__c = res != null && res.getStatusCode() == 200
        );

        insert log;
    }
}
```

## Checklist for Connected Pillar

**API Design:**
- [ ] REST APIs exposed for external systems
- [ ] API documentation complete
- [ ] Versioning strategy implemented
- [ ] Error responses standardized

**Authentication:**
- [ ] Named Credentials for external systems
- [ ] OAuth 2.0 for API access
- [ ] No hardcoded credentials
- [ ] Secure credential storage

**Event-Driven:**
- [ ] Platform Events for decoupling
- [ ] Change Data Capture for sync
- [ ] Event subscribers implemented
- [ ] Error handling for events

**Integration Patterns:**
- [ ] Retry logic for transient failures
- [ ] Circuit breaker for fault tolerance
- [ ] Timeout handling
- [ ] Bulk API for large data volumes

**Monitoring:**
- [ ] Integration logging enabled
- [ ] Error tracking
- [ ] Performance monitoring
- [ ] Alerting for failures

## Additional Resources

- [REST API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_rest.meta/api_rest/)
- [Platform Events Guide](https://developer.salesforce.com/docs/atlas.en-us.platform_events.meta/platform_events/)
- [Named Credentials](https://help.salesforce.com/s/articleView?id=sf.named_credentials_about.htm)
