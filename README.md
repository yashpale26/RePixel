# RePixel – AI-Powered Image Denoising and Reconstruction

**RePixel** is an AI-powered image restoration application designed to reduce noise in digital images and reconstruct clearer images using Deep Learning.

The project combines a Flutter-based Android application, a Python FastAPI backend, and a Convolutional Denoising Autoencoder (DCAE) to process images and generate reconstructed outputs.

## Project Overview

Digital images can contain unwanted noise due to poor lighting, sensor limitations, transmission errors, or other factors. RePixel aims to reduce this noise and improve image quality through deep-learning-based image denoising.

The application supports synthetic noise generation, AI-based image processing, and visual comparison between original, noisy, and reconstructed images.

## Key Features

- Image selection and upload.
- Image information such as resolution and format.
- Synthetic noise configuration.
- Support for Gaussian noise.
- Support for Salt-and-Pepper noise.
- Support for Speckle noise.
- AI-based image denoising and reconstruction.
- Original, noisy, and reconstructed image comparison.
- Experiment management and model configuration comparison.
- Image processing history.
- User authentication and profile management.
- Image quality evaluation using MSE, PSNR, and SSIM when a clean reference image is available.

*Feature availability depends on the current implementation stage.*

## Technology Stack

| Component | Technology |
|---|---|
| Android application | Flutter |
| Programming language | Dart |
| Backend | Python |
| Backend framework | FastAPI |
| Machine Learning | TensorFlow / Keras |
| Deep Learning model | Convolutional Denoising Autoencoder |
| Database | Firebase Cloud Firestore |
| Authentication | Firebase Authentication |
| Image processing | OpenCV, Pillow |
| Evaluation | MSE, PSNR, SSIM |
| API communication | HTTP / REST API |

## System Architecture

The project follows a frontend-backend architecture.

1. The user selects an image through the Flutter application.
2. The application collects image information and noise configuration.
3. The image is sent to the Python FastAPI backend.
4. The backend prepares the image for model inference.
5. The trained Denoising Autoencoder processes the noisy image.
6. The reconstructed image is returned to the application.
7. The application displays the output and relevant evaluation metrics.
8. Firebase stores user information and experiment metadata.

## Denoising Workflow

**Original Image → Synthetic Noise Generation → Noisy Image → Denoising Autoencoder → Reconstructed Image → Quality Evaluation**

The model is trained using noisy images as inputs and their corresponding clean images as targets. It learns to reduce noise while preserving important image details.

## Supported Noise Types

### 1. Gaussian Noise
Random variations in pixel intensity that create a grainy appearance.

### 2. Salt-and-Pepper Noise
Random black and white pixels appearing across the image.

### 3. Speckle Noise
Multiplicative noise that produces a speckled appearance.

## Model Evaluation

RePixel uses image-quality metrics to evaluate reconstruction performance when a clean reference image is available.

- **MSE (Mean Squared Error):** Measures the average squared difference between image pixels.
- **PSNR (Peak Signal-to-Noise Ratio):** Measures reconstruction quality using the signal-to-noise ratio.
- **SSIM (Structural Similarity Index):** Measures similarity in image structure, luminance, and contrast.

For real noisy photographs without a clean reference, reference-based metrics are not available.

## Experiment Management

The experiment module is designed to support:

- Creating and running experiments.
- Configuring noise types and noise levels.
- Selecting trained model versions or configurations.
- Viewing experiment history.
- Comparing experiment results.
- Comparing trained model configurations and latent dimensions.

Different latent dimensions require separately trained and saved model configurations. The application selects between those trained models during inference.

## Project Structure

```text
RePixel/
│
├── pixelrestore_ai/
│   ├── android/
│   ├── assets/
│   ├── lib/
│   ├── test/
│   └── pubspec.yaml
│
├── pixelrestore_backend/
│   ├── api/
│   ├── ml/
│   ├── data_engineering/
│   ├── services/
│   ├── experiments/
│   ├── datasets/
│   ├── models/
│   ├── uploaded_images/
│   ├── reconstructed_images/
│   ├── main.py
│   └── requirements.txt
│
├── README.md
└── .gitignore
```

## Installation and Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio
- Python
- Git
- Firebase project

### 1. Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/RePixel.git
cd RePixel
```

### 2. Set Up the Flutter Application

```bash
cd pixelrestore_ai
flutter pub get
```

Configure Firebase for your Android application using your Firebase project configuration.

Run the application:

```bash
flutter run
```

### 3. Set Up the Python Backend

Open another terminal:

```bash
cd pixelrestore_backend
```

Create a virtual environment:

```bash
python -m venv venv
```

Activate it on Windows:

```bash
venv\Scripts\activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Start the FastAPI server:

```bash
uvicorn main:app --reload
```

### 4. Access the Backend

Once the server is running, open:

- Backend: http://127.0.0.1:8000
- API documentation: http://127.0.0.1:8000/docs
- Health check: http://127.0.0.1:8000/health

For Android Emulator access to a backend running on the development computer, configure the Flutter API base URL to use `http://10.0.2.2:8000` instead of `http://127.0.0.1:8000`.

For a physical Android device, use the computer's reachable local network IP address and ensure both devices can communicate.

## Database

Firebase is used for:

- User authentication.
- User profile information.
- Experiment metadata.
- Experiment history.
- References to processed image results.

Image files should be stored using an appropriate file-storage solution; Firestore is used for metadata and references rather than storing large image files directly.

## Future Enhancements

- Improve reconstruction quality.
- Train and compare multiple Denoising Autoencoder configurations.
- Add additional image restoration techniques.
- Enhance experiment analytics.
- Improve processing performance.
- Add more detailed visual and quantitative comparisons.

## Project Purpose

RePixel is developed as an academic and practical project to demonstrate the application of Deep Learning, image processing, mobile application development, backend API integration, and data management in an image restoration system.

---

**Project Name:** RePixel  
**Project Type:** AI-Based Image Processing and Reconstruction  
**Platform:** Android  
**Frontend:** Flutter & Dart  
**Backend:** Python & FastAPI  
**Machine Learning:** TensorFlow / Keras
