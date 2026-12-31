# NiMo Customer, Admin आणि Manager/Operator — Unified Premium UI व Fast Startup Design

**स्थिती:** मालकाच्या पुनरावलोकनासाठी प्रस्तावित डिझाइन  
**दिनांक:** 2026-12-31  
**शाखा:** `feat/nimo-staging-admin-manager-apps`  
**व्याप्ती:** Customer, Admin आणि Manager/Operator — तिन्ही NiMo Flutter अॅप्सचे Staging UI/UX. तिन्ही अॅप्समध्ये एकसारखी NiMo ब्रँड ओळख; प्रत्येक भूमिकेसाठी स्वतंत्र मेनू, स्क्रीन आणि परवानग्या. डिझाइन/specification בלבד; या कमिटमध्ये अॅप कोड, API, Cloudflare, Firebase किंवा Production बदल नाहीत.

## 1. उद्दिष्ट

सध्याचा साधा Dashboard अधिक व्यावसायिक, स्पष्ट आणि वापरण्यास सोपा करणे. Admin आणि Manager/Operator साठी एकसारखी ब्रँड ओळख ठेवून त्यांच्या कामानुसार वेगवेगळे Dashboard आणि परवानगीनुसार मेनू दाखवणे.

अॅप उघडल्यावर अनावश्यक प्रतीक्षा कमी करून पहिला उपयोगी स्क्रीन लवकर दाखवणे. जलद सुरू होण्यासाठी सुरक्षितता किंवा Google Sign-In/भूमिका पडताळणी वगळली जाणार नाही.

## 2. विद्यमान कोडमधील निरीक्षणे

- `lib/staging/staging_dashboard.dart` मध्ये Admin आणि Manager/Operator साठी एकाच Dashboard widget चा वापर आहे; Admin साठी काही अतिरिक्त AppBar actions आहेत.
- Dashboard मध्ये अर्जांची यादी थेट मुख्य भागात दिसते; स्पष्ट सारांश कार्ड्स आणि Hybrid Navigation नाही.
- `lib/main.dart` मध्ये `runApp()` च्या आधी Firebase initialization सोबत notification initialization, FCM topic subscribe, FCM token fetch आणि token-आधारित दुसरे subscribe await केले जाते.
- त्यामुळे नेटवर्क/FCM प्रतिसाद उशिरा मिळाल्यास Flutter UI सुरू होण्यापूर्वीच वापरकर्त्याला जास्त वेळ थांबावे लागू शकते. हे startup मधील ठोस तपासण्यासारखे कारण आहे; इतर कारणांसाठी profiling आवश्यक आहे.
- `lib/staging/role_gate_screen.dart` मध्ये भूमिका तपासणी पूर्ण होईपर्यंत संरक्षित Dashboard दाखवला जात नाही. ही सुरक्षा कायम ठेवायची आहे.

## 3. डिझाइन प्रणाली

- NiMo ची गुलाबी-पांढरी ब्रँड ओळख कायम.
- हलकी पार्श्वभूमी, स्वच्छ कार्ड्स, सुसंगत कोपरे/अंतर, स्पष्ट मराठी मजकूर आणि अर्थपूर्ण icons.
- Header मध्ये लोगो, “NiMo Online Services”, सध्याची भूमिका, notification आणि profile/logout प्रवेश.
- लहान Android स्क्रीनवर horizontal overflow किंवा कापलेले शीर्षक नको.
- सर्व UI labels शक्यतो मराठीत; तांत्रिक संज्ञा आवश्यक तेथेच.
- कोणतेही dashboard आकडे hardcode करायचे नाहीत. API कडून उपलब्ध नसलेले आकडे लपवायचे किंवा “माहिती उपलब्ध नाही” दाखवायचे.

## 4. Admin Dashboard

### मुख्य स्क्रीन
- स्वागत संदेश आणि “Admin Dashboard” शीर्षक.
- प्रत्यक्ष API डेटावर आधारित सारांश: एकूण अर्ज, प्रलंबित, नवीन/तपासणीसाठी, पूर्ण.
- जलद कृती: नवीन Manager/Operator खाते, अर्ज पाहा, सेवा व्यवस्थापन.
- अलीकडील अर्ज: अर्ज क्रमांक, सेवा/ग्राहक माहिती API मध्ये उपलब्ध असल्यास, स्थिती आणि तपशील उघडण्याची कृती.
- Refresh आणि रिकामी/त्रुटी/loading स्थिती स्पष्टपणे दाखवणे.

### Hybrid Navigation
Bottom bar:
1. मुख्यपृष्ठ
2. अर्ज
3. खाती
4. अधिक

More menu:
- सेवा व्यवस्थापन
- Category व्यवस्थापन
- Manager/Operator खाती
- ग्राहक/वापरकर्ता माहिती (API परवानगी उपलब्ध असल्यास)
- बॅनर आणि बातम्या
- अहवाल/पेमेंट (सध्या कार्यरत API नसल्यास disabled/लवकरच उपलब्ध; खोटे डेटा नाही)
- सूचना
- सेटिंग्ज
- लॉगआउट

Admin-only actions फक्त Admin role मध्येच उपलब्ध. UI लपवणे हे backend authorization चा पर्याय नाही.

## 5. Manager/Operator Dashboard

### मुख्य स्क्रीन
- स्वागत संदेश आणि Manager/Operator भूमिका.
- प्रत्यक्ष API डेटावर आधारित सारांश: माझ्याकडे नेमलेले अर्ज, सुरू असलेले काम, कागदपत्रे/माहिती प्रलंबित, पूर्ण/सादर केलेले काम (API status mapping उपलब्ध असल्यास).
- प्राधान्याने करावयाची कामे आणि अर्ज कार्ड्स.
- अर्ज तपशील उघडणे आणि परवानगी असलेल्या कागदपत्रांचे सुरक्षित डाउनलोड.
- रिकामी यादी, नेटवर्क त्रुटी आणि refresh साठी स्पष्ट स्थिती.

### Hybrid Navigation
Bottom bar:
1. मुख्यपृष्ठ
2. माझे अर्ज
3. सूचना
4. अधिक

More menu:
- सर्व नेमलेले अर्ज
- कागदपत्रे
- पूर्ण/सादर केलेली कामे
- प्रोफाइल
- मदत
- लॉगआउट

Manager/Operator ला Admin खाते व्यवस्थापन, सेवा/Category बदल, इतर वापरकर्त्यांचे खाते किंवा अनधिकृत अर्ज दिसणार नाहीत.

## 6. Fast Startup — व्यावसायिक अॅपसारखा जलद प्रारंभ

### सध्याचा मुख्य अडथळा
`lib/main.dart` मध्ये `runApp()` च्या आधी FCM notification initialization, topic subscription, token retrieval आणि token-आधारित subscription await होत आहेत. या नेटवर्क-आधारित कामांमुळे पहिला Flutter frame उशिरा येऊ शकतो.

### प्रस्तावित सुधारणा
1. Android native splash त्वरित दिसेल; तो NiMo logo/brand शी जुळणारा, हलका आणि स्थिर असेल.
2. आवश्यक Flutter/Firebase initialization पूर्ण झाल्यावर शक्य तितक्या लवकर `runApp()` करणे.
3. FCM token मिळवणे, topic subscription आणि notification channel/setup यांसारखी गैर-अत्यावश्यक कामे पहिला frame दाखवल्यानंतर background मध्ये सुरू करणे.
4. FCM setup अपयशी झाले तरी Login किंवा Dashboard उघडणे अडू नये. Notification सुविधा नंतर retry होईल.
5. Firebase Authentication आणि server-side role verification मात्र वगळायची नाही. पडताळणी चालू असताना branded skeleton/loading screen दिसेल; सुरक्षितता पूर्ण झाल्यावरच संरक्षित माहिती दाखवली जाईल.
6. Dashboard frame आधी पूर्ण अर्ज यादीची वाट पाहू नये. आधी dashboard shell व navigation दाखवून cards/list ला skeleton द्यायचा; API डेटा आल्यानंतरच भरायचा.
7. एकाच वेळी सुरू करता येणाऱ्या स्वतंत्र API विनंत्या parallel करायच्या; duplicate requests, अनावश्यक provider rebuilds आणि build दरम्यान network calls टाळायच्या.
8. API timeout/error असल्यास संपूर्ण अॅप blank/blocked न ठेवता वापरकर्त्याला retry देता यावा.
9. FCM token किंवा संवेदनशील authentication माहिती console/log मध्ये लिहायची नाही.
10. Images/fonts/assets शक्यतो local bundle मध्ये ठेवून पहिल्या स्क्रीनवर मोठ्या network image downloads टाळायचे.

### मोजता येणारी कामगिरी उद्दिष्टे
हे Staging मध्ये प्रत्यक्ष मोजायचे लक्ष्य आहेत; सध्याची हमी किंवा मोजलेला निकाल नाही:
- Warm start: वापरण्यायोग्य पहिला स्क्रीन साधारण 1 सेकंदाच्या आत दाखवण्याचे लक्ष्य.
- Cold start: मध्यम क्षमतेच्या Android फोनवर P50 2.5 सेकंद किंवा कमी आणि P95 4 सेकंद किंवा कमी ठेवण्याचे लक्ष्य.
- नेटवर्क बंद/कमकुवत असताना: login/session तपासणीला आवश्यक वेळ लागू शकतो; तरी app shell आणि स्पष्ट progress/error state लवकर दिसावी.
- FCM/network side task मुळे app launch अडू नये.
- Profile/role verification पूर्ण होण्यापूर्वी protected data दिसू नये.

### Performance तपासणी
- Debug वेळेवर अवलंबून न राहता Profile/Release mode मध्ये मोजमाप.
- Cold start आणि warm start किमान 5 वेळा मोजून median व सर्वाधिक वेळ नोंदवणे.
- Firebase initialization, पहिला frame, role check, पहिला Dashboard frame, पहिला API data यांचे स्वतंत्र timestamps.
- FCM यशस्वी/अयशस्वी, चांगले/कमकुवत नेटवर्क आणि आधीच login असलेले/नवीन login अशा परिस्थितींची चाचणी.
- मोजमापाआधी/नंतरचे आकडे नोंदवून सुधारणा सिद्ध करणे.

## 7. सुरक्षा व विद्यमान कार्यक्षमता

- Google Sign-In आणि विद्यमान Firebase Auth flow कायम.
- Admin Gmail/भूमिका mapping बदलायची नाही.
- Manager/Operator ही एकच संयुक्त भूमिका कायम.
- Role gate आणि Worker कडील server-side authorization कायम; client-side menu filtering पुरेसे मानायचे नाही.
- अर्ज, status, payment, private R2 document upload/download API contracts बदलायचे नाहीत.
- Admin/Manager साठी वेगवेगळ्या परवानग्या UI आणि backend दोन्हीकडे लागू राहतील.
- कोणतेही SMS OTP, सार्वजनिक document URL किंवा secret Flutter app मध्ये आणायचे नाही.

## 8. अंमलबजावणीची क्रमवारी

1. Startup timing instrumentation आणि baseline मोजणे.
2. `main.dart` मधील pre-`runApp` FCM blocking काम कमी करणे; Firebase Auth साठी आवश्यक initialization सुरक्षित ठेवणे.
3. Branded splash, loading skeleton आणि role-gate UX सुधारणे.
4. Shared theme/header/navigation components तयार करणे.
5. Admin Dashboard व menu.
6. Manager/Operator Dashboard व menu.
7. API-backed summary cards, empty/error/retry states.
8. Responsive layout आणि accessibility तपासणी.
9. Tests, analyzer, profile/release startup measurements आणि Android Staging builds.
10. मोबाईलवरील प्रत्यक्ष पडताळणी व निष्कर्ष.

## 9. Acceptance criteria

- Admin आणि Manager/Operator Dashboard वेगळे आणि role-correct असतील.
- Bottom navigation + More menu योग्य destinations उघडतील.
- कोणताही menu item चुकीच्या role ला unauthorized access देणार नाही.
- Dashboard cards फक्त API-verified माहिती दाखवतील.
- Google Sign-In, role check, applications आणि private document flows regression tests पास करतील.
- FCM setup delay/error app launch ला block करणार नाही.
- Profile/Release startup measurements baseline पेक्षा सुधारलेले असतील आणि लक्ष्यांशी तुलना दिलेली असेल.
- लहान Android स्क्रीनवर overflow नसावा.
- Staging builds आणि प्रत्यक्ष device test पुरावे मिळाल्याशिवाय “पूर्ण” घोषित करायचे नाही.

## 10. स्पष्ट मर्यादा

या डिझाइन कमिटमध्ये Flutter implementation, Firebase/Cloudflare configuration, database migration, deployment, PR merge किंवा Production बदल केलेले नाहीत. पुढील implementation plan तयार करण्यापूर्वी मालकाने हा design/specification मजकूर मंजूर करणे आवश्यक आहे.


## 11. Flipkart-inspired premium visual direction (NiMo original branding)

The user requests a polished experience comparable in quality and visual organization to Flipkart's banner and menu patterns. Use familiar e-commerce-style interaction patterns as inspiration, but do not copy Flipkart's logo, wordmark, proprietary artwork, exact screen layouts, text, or distinctive brand assets. NiMo must remain visually identifiable as NiMo.

### Shared visual language
- NiMo pink brand accent, white/light neutral surfaces, strong readable typography, clean spacing, rounded but restrained cards, subtle elevation and clear hierarchy.
- Prominent search/action field where it helps find applications, services, users or records; search must use supported backend data and must not be decorative.
- Polished iconography, consistent category tiles, section headings, clear badges/status chips, and responsive promotional/announcement surfaces.
- Use real NiMo brand artwork and admin-managed banner content. No random external images or placeholder numbers in production screens.

### Customer-facing style patterns (only if Customer app is included in the approved scope)
- Full-width hero banner carousel with correct aspect ratio, image fitting and optional dots/auto-advance; no cropped logo/text and no white side gutters.
- Horizontally scrollable service/category icon rail with Marathi labels.
- Admin-managed promotional/service banners and curated service sections.
- Service cards with clear name, short description, price/eligibility only when verified by API, and a clear next action.
- Persistent bottom navigation for Home, Categories/Services, Applications, Notifications and Profile (final count/order to be reconciled with existing app routes).
- Search and banner clicks must open real service/detail destinations.

### Admin premium dashboard patterns
- Top header with NiMo identity, role label, notification/profile actions.
- Admin announcement/hero banner slot for operational notices (not shopping promotions).
- Visually distinct metric cards and quick-action/category icon grid for Applications, Manager/Operator Accounts, Services, Categories, Banners and Reports.
- Sectioned recent applications list, clear status chips, filter/search controls where backed by API.
- Hybrid bottom navigation plus More menu as specified above.

### Manager/Operator premium dashboard patterns
- Header with NiMo identity and role.
- Work-priority/announcement banner for assigned tasks and important notices.
- Quick-access icon grid for My Applications, Pending Documents, In Progress and Submitted Work, only where supported by API.
- Application cards with status, service name and safe document-download action.
- Hybrid bottom navigation plus More menu as specified above.

### Banner and menu behavior
- Admin-managed banners must support image, title, optional subtitle, active/inactive state, sort order and destination/action only to the extent supported by current content API. Do not invent unsupported CMS fields or silently change the API contract.
- Banner images must load progressively, have a local branded fallback and never block first-screen rendering.
- Menus must be role-specific, grouped by task, use Marathi labels and meaningful icons, and never show unauthorized destinations.
- Avoid excessive animation; use subtle transitions and accessible reduced-motion behavior where feasible.
- On small screens, keep tap targets comfortable and avoid horizontal overflow.

### Scope clarification
The approved scope includes all three apps: Customer, Admin and Manager/Operator. All three share one NiMo design system and brand identity, but each app has its own role-specific navigation, screens, data and permissions. Customer navigation should prioritize service discovery, applications, document upload/status, notifications and profile, reconciled with existing routes. Admin navigation should prioritize operations, applications, account/service management and supported reports. Manager/Operator navigation should prioritize assigned work, documents, status updates and notifications. Never expose Admin-only controls in Customer or Manager/Operator apps. Enforce permissions on the backend as well as in the UI.


## 12. Approved three-app scope and shared NiMo design system

The owner confirmed that the same NiMo brand identity should be used across Customer, Admin and Manager/Operator apps, while each app retains a distinct menu and work experience.

### Shared design system
- One NiMo logo/wordmark treatment, pink-and-white palette, typography scale, icon family, spacing, card shapes, button styles, status chips and banner treatment across all three apps.
- A consistent branded header/splash/loading language, adapted to each app's purpose and available screen space.
- Reusable Flutter theme and UI components where practical; do not force identical page layouts when the workflows differ.
- Consistent accessibility, Marathi-first labels, readable contrast, touch target sizing and small-screen responsiveness.
- Original NiMo assets only; Flipkart is a quality/reference for polished banner and menu organization, not a source to copy branding, artwork or exact layouts.

### Customer app — customer journey
- Home with a full-width, responsive hero/banner area, service/category icon rail, prominent service search and curated service cards.
- Main navigation should make Home, Services/Categories, My Applications, Notifications and Profile easy to reach; reconcile exact destinations with existing routes before implementation.
- Service detail and application entry points must lead to real supported flows.
- Show document upload, application progress/status and customer actions only where the current backend supports them.
- Banners and service content must be API-managed or use clearly branded local fallback content; no fabricated services, prices, eligibility or status counts.

### Admin app — operations journey
- Main navigation: Home, Applications, Accounts and More.
- More menu: Services, Categories, Manager/Operator accounts, customer/user information, banners/news, reports/payments, notifications, settings and logout, with unavailable backend features clearly hidden or marked unavailable rather than simulated.
- Admin dashboard emphasizes operational summary, new/pending applications, account/service quick actions and recent activity.

### Manager/Operator app — assigned-work journey
- Main navigation: Home, My Applications, Notifications and More.
- More menu: assigned applications, permitted document access/download, submitted/completed work, profile, help and logout.
- Dashboard emphasizes assigned tasks, priority/next actions, application status and safe document handling.
- Manager/Operator remains one combined role; no Admin account or service-management controls.

### Data, security and performance constraints
- All counts, banners, services, prices, eligibility, statuses and reports must be grounded in existing API responses. Do not hardcode live-looking operational data.
- Keep existing Google Sign-In, server-side role verification, authorization checks, application APIs and private document access rules intact.
- Customer, Admin and Manager/Operator must not gain access to one another's restricted data or actions.
- Load hero/banner images progressively with correct aspect ratio and local fallback; do not delay first frame or role verification.
- Preserve the fast-startup strategy: render the branded shell quickly, defer non-essential network work, and load dashboard content asynchronously.
- Before coding, map each app's current routes and APIs to the proposed navigation; document unsupported destinations rather than inventing API contracts.
