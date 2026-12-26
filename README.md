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


## Screenshots:
<table>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/d66f455c-e73a-4bc2-b44d-f398b3f1fa51" width="180" height="320" alt="Screenshot 1"/><br/>Screenshot 1</td>
<td align="center"><img src="https://github.com/user-attachments/assets/92555287-e2cc-485e-b1b5-982e7655c6c7" width="180" height="320" alt="Screenshot 2"/><br/>Screenshot 2</td>
<td align="center"><img src="https://github.com/user-attachments/assets/eee01921-70da-4cb8-b136-5a65400f7b08" width="180" height="320" alt="Screenshot 3"/><br/>Screenshot 3</td>
<td align="center"><img src="https://github.com/user-attachments/assets/bf80478e-0aa6-4841-99b5-5a7affee4215" width="180" height="320" alt="Screenshot 4"/><br/>Screenshot 4</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/7562dff9-b1f1-4fbd-82b4-a62dee9cd76e" width="180" height="320" alt="Screenshot 5"/><br/>Screenshot 5</td>
<td align="center"><img src="https://github.com/user-attachments/assets/0be6e30d-a843-4b47-95fa-d020b273b04e" width="180" height="320" alt="Screenshot 6"/><br/>Screenshot 6</td>
<td align="center"><img src="https://github.com/user-attachments/assets/d035b347-a7ff-4742-b0a2-87320813e857" width="180" height="320" alt="Screenshot 7"/><br/>Screenshot 7</td>
<td align="center"><img src="https://github.com/user-attachments/assets/3c352b32-707d-4eb0-8ce4-6441ce8e04e0" width="180" height="320" alt="Screenshot 8"/><br/>Screenshot 8</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/473ca5ec-5f99-41da-84c6-388b26411415" width="180" height="320" alt="Screenshot 9"/><br/>Screenshot 9</td>
<td align="center"><img src="https://github.com/user-attachments/assets/75a24190-5efa-41c9-a1a6-e59eaa4eee2e" width="180" height="320" alt="Screenshot 10"/><br/>Screenshot 10</td>
<td align="center"><img src="https://github.com/user-attachments/assets/cb490daf-1736-4808-905f-b21918b423d3" width="180" height="320" alt="Screenshot 11"/><br/>Screenshot 11</td>
<td align="center"><img src="https://github.com/user-attachments/assets/27f7e731-8dde-4576-b650-b669de61394a" width="180" height="320" alt="Screenshot 12"/><br/>Screenshot 12</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/798088de-aace-4ea7-8888-e80d0a1b06db" width="180" height="320" alt="Screenshot 13"/><br/>Screenshot 13</td>
<td align="center"><img src="https://github.com/user-attachments/assets/192c638e-83a1-4e73-9fbf-bc8eae769980" width="180" height="320" alt="Screenshot 14"/><br/>Screenshot 14</td>
<td align="center"><img src="https://github.com/user-attachments/assets/dcbf9753-e98c-4fa1-89a8-cf56d9e2ca0f" width="180" height="320" alt="Screenshot 15"/><br/>Screenshot 15</td>
<td align="center"><img src="https://github.com/user-attachments/assets/a1f10f61-fb3d-4234-9f6d-983144ad7955" width="180" height="320" alt="Screenshot 16"/><br/>Screenshot 16</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/8a22ba76-c8f9-4140-bd1a-3dc56249edf9" width="180" height="320" alt="Screenshot 17"/><br/>Screenshot 17</td>
<td align="center"><img src="https://github.com/user-attachments/assets/6ed7fbc6-3e54-4921-aaf4-e648e002fc10" width="180" height="320" alt="Screenshot 18"/><br/>Screenshot 18</td>
<td align="center"><img src="https://github.com/user-attachments/assets/c8f7ab02-d37e-4dde-9983-4ef65577a2f2" width="180" height="320" alt="Screenshot 19"/><br/>Screenshot 19</td>
<td align="center"><img src="https://github.com/user-attachments/assets/c54034a9-29d6-448d-8a05-b99787a4ea58" width="180" height="320" alt="Screenshot 20"/><br/>Screenshot 20</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/da17fc3e-d8a7-4b50-bed0-8b060f824dbe" width="180" height="320" alt="Screenshot 21"/><br/>Screenshot 21</td>
<td align="center"><img src="https://github.com/user-attachments/assets/e370725b-6220-42dc-820d-2446510772a7" width="180" height="320" alt="Screenshot 22"/><br/>Screenshot 22</td>
<td align="center"><img src="https://github.com/user-attachments/assets/54719603-23a6-433a-8708-ee7dce5d28b5" width="180" height="320" alt="Screenshot 23"/><br/>Screenshot 23</td>
<td align="center"><img src="https://github.com/user-attachments/assets/3f1eca90-f108-4b26-9ea6-54220a6ccbb4" width="180" height="320" alt="Screenshot 24"/><br/>Screenshot 24</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/ceea886e-bf51-4ec9-991d-83b80c570d09" width="180" height="320" alt="Screenshot 25"/><br/>Screenshot 25</td>
<td align="center"><img src="https://github.com/user-attachments/assets/dde4cfd4-2c3c-4f44-b1b9-2cbb4d06c87b" width="180" height="320" alt="Screenshot 26"/><br/>Screenshot 26</td>
<td align="center"><img src="https://github.com/user-attachments/assets/47732bcb-41bf-4d92-b2d6-fa75459c2ca7" width="180" height="320" alt="Screenshot 27"/><br/>Screenshot 27</td>
<td align="center"><img src="https://github.com/user-attachments/assets/4193cf79-82da-466f-8e8f-316aef2e07ee" width="180" height="320" alt="Screenshot 28"/><br/>Screenshot 28</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/aebeeacb-f79c-46e8-8333-f7baa3fc3934" width="180" height="320" alt="Screenshot 29"/><br/>Screenshot 29</td>
<td align="center"><img src="https://github.com/user-attachments/assets/5efd9a34-1db1-415c-89fb-9c2e8dfceac3" width="180" height="320" alt="Screenshot 30"/><br/>Screenshot 30</td>
<td align="center"><img src="https://github.com/user-attachments/assets/60bed557-7187-43ed-b069-8c5f0abd8b3e" width="180" height="320" alt="Screenshot 31"/><br/>Screenshot 31</td>
<td align="center"><img src="https://github.com/user-attachments/assets/3946d6aa-d6f0-436b-a6a2-66e7987842a4" width="180" height="320" alt="Screenshot 32"/><br/>Screenshot 32</td>
</tr>
<tr>
<td align="center"><img src="https://github.com/user-attachments/assets/5deac48c-980b-4071-afca-94e2ee95289d" width="180" height="320" alt="Screenshot 33"/><br/>Screenshot 33</td>
<td align="center"><img src="https://github.com/user-attachments/assets/22bd70a7-80f0-4ed4-89c3-b04d8e6c4b00" width="180" height="320" alt="Screenshot 34"/><br/>Screenshot 34</td>
<td align="center"><img src="https://github.com/user-attachments/assets/89047204-aa4c-4cdb-b3d6-aa9c96918d2c" width="180" height="320" alt="Screenshot 35"/><br/>Screenshot 35</td>
<td></td>
</tr>
</table>



