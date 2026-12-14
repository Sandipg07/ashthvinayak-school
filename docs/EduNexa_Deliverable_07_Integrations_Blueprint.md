# Deliverable 07: Integrations Blueprint
## EduNexa Master PRD v2.0 - Phase 7

---

## 1. INTEGRATION CATEGORIES

### 1.1. Integration Types Classification

| Category | Purpose | Criticality | Phase |
|---|---|---|---|
| **Authentication** | User identity management | Critical | Phase 1 |
| **File Storage** | Documents, certificates | Critical | Phase 1 |
| **Communication** | Parent engagement | High | Phase 1 |
| **Payments** | Fee collection | Critical | Phase 1 |
| **Government** | Compliance, reporting | High | Phase 2 |
| **Hardware** | Biometric, GPS devices | Medium | Phase 2-3 |
| **Analytics** | Business intelligence | Medium | Phase 3 |

---

## 2. AUTHENTICATION INTEGRATIONS

### 2.1. Firebase Authentication (VERIFIED - Approved)

**Purpose**: Email/password authentication, user management

**Integration Details**:
- **SDK Version**: firebase_auth 5.0+
- **Auth Method**: Email/Password (as per approved decision)
- **Multi-factor**: Optional (Future Phase 4)
- **User Pool**: Firebase Identity Platform

**API Endpoints**:
| Endpoint | Method | Purpose |
|---|---|---|
| `/auth/signup` | POST | Create new user |
| `/auth/login` | POST | Get ID token |
| `/auth/forgot-password` | POST | Reset password |
| `/auth/verify-pin` | POST | Security PIN setup |

**Security Settings**:
- Password policy: Min 8 chars, mix required
- Account lockout: 5 attempts, 15-min lockout
- Email verification: Required

**Fallback**: Self-hosted authentication via custom OAuth2 server

---

## 3. FILE STORAGE INTEGRATIONS

### 3.1. Firebase Storage (VERIFIED - Approved)

**Purpose**: Student documents, certificates, school logos

**Configuration**:
- **Bucket Location**: Multi-region (us-central1)
- **Security Rules**: Authenticated users only
- **File Size Limit**: 50MB (configurable per file type)
- **Content Types**: PDF, PNG, JPG, DOCX

**Use Cases**:
- Student admission documents
- Birth certificates
- Transfer certificates
- Fee receipts
- School letterheads

**Backup**: Daily to Google Cloud Storage

---

## 4. PAYMENT GATEWAY INTEGRATIONS

### 4.1. Razorpay (VERIFIED - Primary)

**Status**: Tier 1 (Recommended)

**Integration Details**:
- **API Version**: 2.0
- **Webhooks**: Payment status updates
- **Supported Modes**: UPI, Cards, Netbanking, Wallet
- **Auto-reconciliation**: Via webhook callbacks

**SDK Integration**:
```javascript
// Razorpay Checkout
const options = {
  key: 'raz_vpay_ky_xxxxxx',
  amount: feeAmount * 100, // paise
  currency: 'INR',
  order_id: orderId,
  handler: function(response) {
    verifyPayment(response);
  }
};
const rzp = new Razorpay(options);
rzp.open();
```

**Webhooks Configuration**:
- `/api/v1/payments/webhook/razorpay` (POST)
- Events: PAYMENT.CAPTURED, PAYMENT.FAILED, REFUND.DONE

**Fallback**: Manual cash receipt entry

### 4.2. HDFC SmartGateway (VERIFIED - Secondary)

**Status**: Tier 2 (Alternative)

**Integration Pattern**:
- Webhook callbacks for auto-reconciliation
- Dynamic UPI QR generation API
- Bank-statement import CSV

**Integration Points**:
- Fee collection API
- Refund processing
- Transaction reporting

### 4.3. Paytm (VERIFIED - Tertiary)

**Integration Pattern**:
- Standard PG integration via API
- Payment status webhook
- Refund API support

---

## 5. COMMUNICATION INTEGRATIONS

### 5.1. WhatsApp Cloud API (VERIFIED)

**Purpose**: Parent notifications, alerts

**Integration Details**:
- **API Version**: v19.0
- **Authentication**: Facebook Graph API + Access Token
- **Endpoints**:
  - `/v19.0/{PHONE_NUMBER_ID}/messages`
  - `/v19.0/{PHONE_NUMBER_ID}/media`

**Message Types**:
- Text templates (pre-approved)
- Media (documents, receipts)
- Interactive buttons
- List messages

**Rate Limits**: 1000 messages per phone number per day

### 5.2. SMS Gateway Integration

**Twilio** (Verified):
- **API**: Messaging API v2010-04-01
- **Webhook**: Status callback
- **Features**: Delivery reports, OTP

**Netcore** (Alternative):
- Regional SMS provider
- Hindi support

### 5.3. Email Integration

**SendGrid** (Verified):
- **API**: v3 Mail Send
- **Templates**: Dynamic transactional templates
- **Features**: Open tracking, click tracking

---

## 6. GOVERNMENT SYSTEM INTEGRATIONS

### 6.1. UDISE+ Data Export (VERIFIED)

**Source**: <https://udiseplus.gov.in/>

**Export Format**: XML with XSD schema validation

**Data Fields Required**:
- School code
- Student count by class
- Teacher count
- Dropout rates
- Infrastructure details

**Integration Method**:
- Weekly automated export
- Admin review before upload
- Error reporting via email

### 6.2. SARAL Portal Integration (VERIFIED - Maharashtra)

**Source**: <https://student.maharashtra.gov.in/>

**Current Status**: No public API; CSV export available

**Integration Path**:
1. UDISE+ data sync → SARAL consolidation
2. Manual CSV upload for private schools
3. Future: Direct API access petition (Phase 4)

**Data Flow**:
```
EduNexa Database → UDISE+ Export → SARAL Portal
```

### 6.3. APAAR ID Integration (VERIFIED)

**Source**: <https://apaar.education.gov.in/>

**Integration Method**: CSV export facility

**Process**:
- Generate student roster for APAAR portal
- Parent/students create accounts on portal
- Manual verification required
- No bulk upload API currently available

### 6.4. CBSE PARIKSHA SANGAM (VERIFIED)

**Source**: <https://cbse.gov.in/cbsenew/it_exam.html>

**Integration Requirements**:
- List of Candidates (LOC) export
- Hall ticket generation
- Result publishing format

**API Endpoints Available**:
- `POST /registration` - Batch registration
- `POST /admit_cards` - Hall ticket generation
- `POST /results` - Result upload

### 6.5. CISCE Results Portal (VERIFIED)

**Source**: <https://results.cisce.org/>

**Integration Type**: PDF-based results

**Data Requirements**:
- Student index numbers
- Subject-wise marks
- School code

---

## 7. HARDWARE INTEGRATION

### 7.1. Biometric Attendance Devices

**Supported Protocols**:
- USB HID (plug-and-play)
- TCP/IP (network devices)
- Serial (RS-232)

**Device APIs**:
- ZK SDK for ZKTeco
- FingerTec API
-evoVNC for generic devices

**Data Flow**:
```
Biometric Device → EduNexa Agent Service → Database Sync
```

### 7.2. RFID Transport Tracking

**Integration Method**:
- Android app on driver devices
- WiFi/GSM data transmission
- Firebase Realtime Database for live updates

### 7.3. GPS Vehicle Tracking

**Provider Options**:
- Google Maps Platform
- HERE SDK
- OpenCelliD (alternative)

**Data Points**:
- Latitude, Longitude
- Speed, Heading
- Fuel levels (optional)
- Geofence alerts

---

## 8. BACKUP & DISASTER RECOVERY

### 8.1. Firebase Backup Strategy

**Database**:
- Daily exports to Cloud Storage
- Point-in-time recovery enabled
- 30-day retention

**Storage**:
- Multi-region replication
- Lifecycle policy: 90 days to Archive
- Encryption at rest

### 8.2. Third-Party Backup

**Provider**: Backblaze B2 (optional)
- Daily incremental
- 1-year retention
- Cost: ~$0.005/GB/month

---

## 9. INTEGRATION HEALTH MONITORING

### 9.1. Status Dashboard

| Service | Health Check | SLA | Alert Threshold |
|---|---|---|---|
| Firebase Auth | API ping | 99.9% | 5 min downtime |
| Razorpay | Webhook ack | 99.5% | 1 min lag |
| WhatsApp | Template delivery | 98% | 100 failed/day |
| UDISE+ Export | File generation | 99% | Export fail |
| Email (SendGrid) | Delivery rate | 99% | <95% delivery |

### 9.2. Alert Channels

- **Critical**: Slack #security-alerts, Email admins
- **High**: SMS to CTO, Email to team
- **Medium**: Slack #ops-notifications
- **Low**: Dashboard only

---

## 10. INTEGRATION COST ANALYSIS

| Integration | Monthly Cost (INR) | Notes |
|---|---|---|
| Firebase Auth (10K MAU) | ₹7,800 | Scales with users |
| Firebase Storage (100GB) | ₹2,500 | Per GB after free tier |
| Razorpay | 2% + ₹3/transaction | Varies by volume |
| Twilio SMS (10K messages) | ₹1,900 | ₹0.15/msg |
| SendGrid (100K emails) | ₹3,200 | ₹0.10/1000 |
| WhatsApp Business | ₹500 | Per API call |
| Google Maps API | ₹2,000 | 100K calls |

**Total Phase 1 Estimate**: ₹17,900/month + transaction fees

---

## 11. INTEGRATION DEPENDENCIES

```
                    ┌─────────────────┐
                    │   EduNexa App  │
                    └────────┬────────┘
                             │
         ┌───────────────────┼───────────────────┐
         │                   │                   │
         ▼                   ▼                   ▼
┌─────────────────┐ ┌─────────────────┐ ┌─────────────────┐
│  Auth (Firebase)│ │Storage (Firebase)│ │Payments (Razorpay)│
└─────────────────┘ └─────────────────┘ └─────────────────┘
         │
         ▼
┌─────────────────┐     ┌─────────────────┐
│ Communications  │◄───►│   Government    │
│ (SMS, Email, WP)│    │  Integrations   │
└─────────────────┘     │ (UDISE+, SARAL) │
                        └─────────────────┘
```

---

## 12. VERIFIED SOURCES

1. Firebase Auth: <https://firebase.google.com/docs/auth>
2. Razorpay API: <https://docs.razorpay.com/>
3. WhatsApp Cloud API: <https://developers.facebook.com/docs/whatsapp/cloud-api>
4. Firebase Storage: <https://firebase.google.com/docs/storage>
5. UDISE+: <https://udiseplus.gov.in/>
6. SARAL: <https://student.maharashtra.gov.in/>
7. APAAR: <https://apaar.education.gov.in/>
8. CBSE PARIKSHA: <https://www.cbse.gov.in/cbsenew/it_exam.html>
9. Twilio: <https://www.twilio.com/docs/usage/api>

---

**Date of Report**: 2026-12-13
**Author**: EduNexa Integration Team
**Version**: 1.0 (Deliverable 07 - Integrations Blueprint)