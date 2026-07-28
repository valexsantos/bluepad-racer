// =============================================================================
// bluepad-racer - ESP32 Bluetooth RC Car Controller
// =============================================================================
//
// Board: ESP32 Bluepad32 (DOIT ESP32 DevKit V1)
//
// Features:
//   - Bluetooth gamepad control via Bluepad32
//   - Servo steering (right stick X-axis)
//   - DC motor throttle (right stick Y-axis)
//   - Battery voltage monitoring with LED indicators
//
// Wiring:
//   GPIO18 -> Servo Signal
//   GPIO25 -> TB6612 PWMA
//   GPIO26 -> TB6612 AIN1
//   GPIO27 -> TB6612 AIN2
//   GPIO33 -> TB6612 STBY
//   GPIO34 -> Battery ADC (voltage divider)
//   GPIO12 -> Green LED
//   GPIO13 -> Yellow LED
//   GPIO14 -> Red LED
//
// =============================================================================

#include <Bluepad32.h>
#include <ESP32Servo.h>

// ============================================
// Configuration & Pin Definitions
// ============================================

// Servo
const int SERVO_PIN = 18;
const int SERVO_MIN_ANGLE = 45;
const int SERVO_MAX_ANGLE = 125;
const int SERVO_CENTER = 90;

// TB6612FNG Motor Driver
const int PWMA = 25;
const int AIN1 = 26;
const int AIN2 = 27;
const int STBY = 33;

// Battery Monitor
const int batteryAdcPin = 34;
const int ledGreen = 12;
const int ledYellow = 13;
const int ledRed = 14;

// Voltage Divider (22kΩ + 10kΩ)
const float R1 = 22000.0;
const float R2 = 10000.0;
const float dividerFactor = (R1 + R2) / R2; // 3.2

// PWM Configuration
const int pwmChannel = 0;
const int pwmFreq = 1000;
const int pwmResolution = 8;

// Controller Thresholds
const int DEADZONE = 5;
const int MIN_SPEED = 20;
const int MAX_SPEED = 255;

// ============================================
// Global Variables
// ============================================

Servo steeringServo;
ControllerPtr myControllers[BP32_MAX_GAMEPADS];

// ============================================
// Bluepad32 Controller Handling
// ============================================

void onConnectedController(ControllerPtr controller) {
    for (int i = 0; i < BP32_MAX_GAMEPADS; i++) {
        if (myControllers[i] == nullptr) {
            Serial.printf("Controller connected, index=%d\n", i);
            ControllerProperties properties = controller->getProperties();
            Serial.printf("Model: %s, VID=0x%04x, PID=0x%04x\n",
                         controller->getModelName().c_str(),
                         properties.vendor_id,
                         properties.product_id);
            myControllers[i] = controller;
            break;
        }
    }
}

void onDisconnectedController(ControllerPtr ctl) {
    for (int i = 0; i < BP32_MAX_GAMEPADS; i++) {
        if (myControllers[i] == ctl) {
            Serial.printf("Controller disconnected from index=%d\n", i);
            myControllers[i] = nullptr;
            stopCar();
            break;
        }
    }
}

void processGamepad(ControllerPtr ctl) {
    // Handle button A - LED color change
    static int colorIdx = 0;
    if (ctl->a()) {
        switch (colorIdx % 3) {
            case 0: ctl->setColorLED(255, 0, 0); break;   // Red
            case 1: ctl->setColorLED(0, 255, 0); break;   // Green
            case 2: ctl->setColorLED(0, 0, 255); break;   // Blue
        }
        colorIdx++;
    }

    // Handle button B - Player LEDs
    static int led = 0;
    if (ctl->b()) {
        led++;
        ctl->setPlayerLEDs(led & 0x0f);
    }

    // Handle button X - Rumble feedback
    if (ctl->x()) {
        ctl->playDualRumble(0, 250, 0x80, 0x40);
    }

    handleControllerInput(ctl);
}

void processControllers() {
    for (auto controller : myControllers) {
        if (controller && controller->isConnected() && controller->hasData()) {
            if (controller->isGamepad()) {
                processGamepad(controller);
            }
        }
    }
}

// ============================================
// Motor Control (TB6612FNG)
// ============================================

void stopCar() {
    analogWrite(PWMA, 0);
}

void handleControllerInput(ControllerPtr ctl) {
    // Steering (right stick X-axis)
    int rx = ctl->axisRX();
    int angle = map(rx, -508, 512, SERVO_MIN_ANGLE, SERVO_MAX_ANGLE);
    steeringServo.write(angle);

    // Throttle (right stick Y-axis, inverted)
    int y = -ctl->axisY();
    int speed = map(abs(y), -4, 508, MIN_SPEED, MAX_SPEED);

    if (y > DEADZONE) {
        // Forward
        digitalWrite(AIN1, HIGH);
        digitalWrite(AIN2, LOW);
    } else if (y < -DEADZONE) {
        // Reverse
        digitalWrite(AIN1, LOW);
        digitalWrite(AIN2, HIGH);
    } else {
        // Stop
        digitalWrite(AIN1, LOW);
        digitalWrite(AIN2, LOW);
        speed = 0;
    }

    analogWrite(PWMA, speed);
}

// ============================================
// Battery Monitor
// ============================================

void batteryCheck() {
    float millivoltsADC = analogReadMilliVolts(batteryAdcPin);
    float voltsADC = millivoltsADC / 1000.0;
    float batteryVoltage = voltsADC * dividerFactor;

    Serial.printf("Battery: %.2fV\n", batteryVoltage);

    // LED indicator logic
    if (batteryVoltage >= 7.6) {
        // High - all LEDs on
        digitalWrite(ledGreen, HIGH);
        digitalWrite(ledYellow, HIGH);
        digitalWrite(ledRed, HIGH);
    } else if (batteryVoltage >= 6.8) {
        // Medium - yellow and red
        digitalWrite(ledGreen, LOW);
        digitalWrite(ledYellow, HIGH);
        digitalWrite(ledRed, HIGH);
    } else if (batteryVoltage >= 6.5) {
        // Low - red only
        digitalWrite(ledGreen, LOW);
        digitalWrite(ledYellow, LOW);
        digitalWrite(ledRed, HIGH);
    } else {
        // Critical - blink red
        digitalWrite(ledGreen, LOW);
        digitalWrite(ledYellow, LOW);
        digitalWrite(ledRed, HIGH);
        delay(200);
        digitalWrite(ledRed, LOW);
        delay(200);
    }
}

// ============================================
// Initialization
// ============================================

void initPins() {
    // Motor driver pins
    pinMode(AIN1, OUTPUT);
    pinMode(AIN2, OUTPUT);
    pinMode(STBY, OUTPUT);
    digitalWrite(STBY, HIGH);

    // LED pins
    pinMode(ledGreen, OUTPUT);
    pinMode(ledYellow, OUTPUT);
    pinMode(ledRed, OUTPUT);
}

void initPWM() {
    ledcSetup(pwmChannel, pwmFreq, pwmResolution);
    ledcAttachPin(PWMA, pwmChannel);
}

void initServo() {
    steeringServo.attach(SERVO_PIN);
    steeringServo.write(SERVO_CENTER);
}

void initBluetooth() {
    BP32.setup(&onConnectedController, &onDisconnectedController);
    BP32.enableVirtualDevice(false);
}

// ============================================
// Arduino Setup & Loop
// ============================================

void setup() {
    Serial.begin(115200);
    Serial.printf("Firmware: %s\n", BP32.firmwareVersion());

    const uint8_t* addr = BP32.localBdAddress();
    Serial.printf("BD Addr: %2X:%2X:%2X:%2X:%2X:%2X\n",
                 addr[0], addr[1], addr[2], addr[3], addr[4], addr[5]);

    initPins();
    initPWM();
    initServo();
    initBluetooth();

    stopCar();
}

void loop() {
    bool dataUpdated = BP32.update();
    if (dataUpdated) {
        processControllers();
    }

    delay(100);
}
