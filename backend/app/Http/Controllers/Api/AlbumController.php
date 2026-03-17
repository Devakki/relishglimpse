<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Album;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class AlbumController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $photographer = $request->user()->photographer;
        $albums = Album::where('photographer_id', $photographer->id)
            ->withCount('photos')
            ->latest()
            ->paginate(20);

        return response()->json($albums);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'client_name' => 'required|string|max:255',
            'event_name' => 'required|string|max:255',
            'access_code' => 'nullable|string|max:100',
            'event_date' => 'nullable|date',
        ]);

        $photographer = $request->user()->photographer;
        $album = Album::create([
            ...$data,
            'photographer_id' => $photographer->id,
        ]);

        return response()->json($album, 201);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $photographer = $request->user()->photographer;
        $album = Album::where('photographer_id', $photographer->id)
            ->with('photos')
            ->findOrFail($id);

        // Attach signed URLs so the app can display photos
        $album->photos->transform(function ($photo) {
            $photo->original_url = Storage::disk('s3')->temporaryUrl($photo->original_path, now()->addHours(6));
            $photo->thumbnail_url = Storage::disk('s3')->temporaryUrl($photo->thumbnail_path, now()->addHours(6));
            return $photo;
        });

        return response()->json($album);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $photographer = $request->user()->photographer;
        $album = Album::where('photographer_id', $photographer->id)->findOrFail($id);

        $data = $request->validate([
            'client_name' => 'sometimes|string|max:255',
            'event_name' => 'sometimes|string|max:255',
            'access_code' => 'nullable|string|max:100',
            'event_date' => 'nullable|date',
        ]);

        $album->update($data);

        return response()->json($album->fresh());
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $photographer = $request->user()->photographer;
        $album = Album::where('photographer_id', $photographer->id)
            ->with('photos')
            ->findOrFail($id);

        foreach ($album->photos as $photo) {
            Storage::disk('s3')->delete([$photo->original_path, $photo->thumbnail_path]);
        }

        // Remove cached zip archive if it exists
        $zipKey = "zips/{$album->id}/{$album->share_token}.zip";
        Storage::disk('s3')->delete($zipKey);

        $album->delete();

        return response()->json(['message' => 'Album deleted.']);
    }

    public function shareLink(Request $request, int $id): JsonResponse
    {
        $photographer = $request->user()->photographer;
        $album = Album::where('photographer_id', $photographer->id)->findOrFail($id);

        return response()->json([
            'share_token' => $album->share_token,
            'share_url' => config('app.url') . '/client/' . $album->share_token,
        ]);
    }
}
