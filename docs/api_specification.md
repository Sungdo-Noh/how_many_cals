# 오칼몇 (HowManyCals) API 명세서 및 통신 요구사항 정리

이 문서는 프론트엔드 코드(`lib/data/models.dart`)를 기반으로 분석한 전체 API 요구사항과, 백엔드 연동 시 필요한 명세를 정리한 문서입니다.

---

## 1. 회원가입 및 로그인 (현재 구현 중)

**기능:** 회원가입 (`/user/signup`)
- **HTTP Method:** `POST`
- **Request Body (JSON):**
  ```json
  {
    "email": "test@test.com",
    "password": "Abcd!1234"
  }
  ```
- **Response (Success - 200):**
  ```json
  {
    "code": 1000,
    "success": true,
    "message": "회원가입에 성공했어요.",
    "data": {
      "accessToken": "eyJhb..."
    }
  }
  ```

**기능:** 로그인 (`/user/signin`)
- **HTTP Method:** `POST`
- **Request Body (JSON):**
  ```json
  {
    "email": "test@test.com",
    "password": "Abcd!1234"
  }
  ```
- **Response (Success - 200):**
  ```json
  {
    "code": 1010,
    "success": true,
    "message": "로그인에 성공했어요.",
    "data": {
      "accessToken": "eyJhb..."
    }
  }
  ```

**기능:** 프로필 정보 입력/수정 (`/user/profile`)
- **HTTP Method:** `POST`
- **인증:** `Bearer {accessToken}`
- **Request Body (JSON):**
  ```json
  {
    "nickname": "홍길동",
    "gender": "MALE",
    "height": 175,
    "weight": 70,
    "activityLevel": "MEDIUM"
  }
  ```
  *(각 필드의 제약 조건: 닉네임 2~12자, 성별 필수, 키 50~230, 몸무게 20~300, 활동량 종류)*
- **Response (Success - 200):**
  ```json
  {
    "code": 1009,
    "success": true,
    "message": "추가 정보 입력에 성공했어요.",
    "data": null
  }
  ```
- **주요 에러 코드 (400, 1002~1005, 1008, 1013):**
  - 1013: 이미 사용 중인 닉네임
  - 400: 필드 형식 문제 (키, 몸무게 범위 오류 등)

*(참고: 플러터 앱 내에서는 `lib/data/auth_service.dart` 파일에서 위 내용을 다루고 있습니다.)*

---

## 2. 사진 전송 (AI 음식 분석 파트)

> **⚠️ 아키텍처 주의사항 (매우 중요)**
> 명찬님이 작성해주신 `[AI 서버]` API 명세는 비동기 처리(Async) 및 콜백(Webhook) 기반입니다.
> 스마트폰(Flutter 앱)은 외부 서버에서 찔러주는 Webhook을 직접 받을 수 없기 때문에, 이 API는 **앱 ↔ AI 서버 직접 통신용이 아니라, 메인 백엔드(Spring) ↔ AI 서버 간의 서버 대 서버 통신용**입니다.
> 
> 따라서 실제 흐름은 다음과 같아야 합니다:
> 1. **앱 ➡ 메인 백엔드:** 앱에서 크롭한 160x160 이미지 파일을 메인 서버에 전송 (기존 `multipart/form-data` 방식 유지 필요)
> 2. **메인 백엔드 ➡ AI 백엔드:** 메인 서버가 이미지를 S3 등에 저장 후 만들어진 `image_url`을 아래 명세대로 AI 서버에 전송 (`/api/v1/analyze`)
> 3. **AI 백엔드 ➡ 메인 백엔드:** 추론 완료 후 메인 서버의 `callback_url` 로 결과 전송
> 4. **메인 백엔드 ➡ 앱:** 메인 서버가 저장해둔 분석 결과를 앱에 응답 (Polling 또는 Socket/SSE 방식 필요)

### 2.1 [메인 백엔드 ➡ AI 서버] 음식 이미지 추론 명세 (명찬님 작성)
- **Endpoint:** `/api/v1/analyze`
- **HTTP Method:** `POST`
- **설명:** 음식 이미지 추론 비동기 엔드포인트
- **인증:** `X-API-Key: {PI5_API_KEY}`
- **Request Content-Type:** `application/json`
  ```json
  {
    "ai_log_id": 123,
    "image_url": "https://서버주소/image.jpg",
    "callback_url": "http://localhost:8080/api/ai/callback"
  }
  ```
- **Response (202 Accepted):** (즉시 응답, 실제 결과 아님)
  ```json
  {
    "status": "processing",
    "ai_log_id": 123
  }
  ```
- **Callback (추론 완료 후 메인 서버로 도착하는 결과):**
  ```json
  {
    "analysis_status": "SUCCESS",
    "model_version": "v1.0.0",
    "inference_time_ms": 87,
    "candidates": [
      { "ai_model_index": 42, "confidence_score": 0.9132, "food_name": "김치찌개" },
      { "ai_model_index": 7,  "confidence_score": 0.0521, "food_name": "된장찌개" }
    ],
    "error_message": null,
    "ai_log_id": 123
  }
  ```

---

## 3. 식사/칼로리 기록 관리
- **일일 데이터 조회 (Get Daily Data)**
  - 날짜별 총 섭취 칼로리 및 식사(아침/점심/저녁) 목록을 불러옵니다(`DayData`).
- **음식 검색 및 추가**
  - 음식 이름으로 DB를 검색하고(`ManualFood`), 내가 먹은 끼니로 등록합니다.

---

## 4. 체중 및 통계 (Weight & Stats)
- **체중 기록 & 조회**
  - 날짜별 체중(`WeightEntry`)을 추가하고, 기간별 체중 변화 그래프용 데이터를 불러옵니다.

---

## 5. AI 식단 추천 (Meal Recommendation)
- **맞춤형 식단 조회**
  - 모자란 영양소를 기반으로 아침/점심/저녁/간식 추천 식단(`MealRecommendation`)을 받아옵니다.
