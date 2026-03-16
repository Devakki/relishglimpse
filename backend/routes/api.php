<?php

use App\Http\Controllers\Api\AlbumController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ClientController;
use App\Http\Controllers\Api\PhotoController;
use App\Http\Controllers\Api\PhotographerController;
use Illuminate\Support\Facades\Route;

// Auth
Route::prefix('auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login']);
    Route::middleware('auth:sanctum')->group(function () {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::get('/me', [AuthController::class, 'me']);
    });
});

// Photographer (authenticated)
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/photographer/{id}', [PhotographerController::class, 'show']);
    Route::put('/photographer/profile', [PhotographerController::class, 'updateProfile']);
    Route::post('/photographer/profile/photo', [PhotographerController::class, 'uploadProfilePhoto']);
    Route::post('/photographer/portfolio', [PhotographerController::class, 'uploadPortfolioPhoto']);
    Route::delete('/photographer/portfolio/{id}', [PhotographerController::class, 'deletePortfolioPhoto']);

    // Albums
    Route::get('/albums', [AlbumController::class, 'index']);
    Route::post('/albums', [AlbumController::class, 'store']);
    Route::get('/albums/{id}', [AlbumController::class, 'show']);
    Route::put('/albums/{id}', [AlbumController::class, 'update']);
    Route::delete('/albums/{id}', [AlbumController::class, 'destroy']);
    Route::get('/albums/{id}/share-link', [AlbumController::class, 'shareLink']);

    // Photos
    Route::post('/albums/{id}/photos', [PhotoController::class, 'bulkUpload']);
    Route::delete('/photos/{id}', [PhotoController::class, 'destroy']);
    Route::get('/albums/{id}/download', [PhotoController::class, 'download']);
});

// Public photographer portfolio (no auth required)
Route::get('/portfolio/{id}', [PhotographerController::class, 'show']);
Route::get('/portfolio/by-token/{token}', [PhotographerController::class, 'showByToken']);

// Client access (unauthenticated)
Route::prefix('client')->group(function () {
    Route::post('/access', [ClientController::class, 'access']);
    Route::get('/album/{token}', [ClientController::class, 'gallery']);
    Route::post('/favorite', [ClientController::class, 'favorite']);
    Route::get('/photos/{photoId}/download', [ClientController::class, 'downloadPhoto']);
    Route::get('/album/{token}/download', [ClientController::class, 'downloadAlbum']);
});
