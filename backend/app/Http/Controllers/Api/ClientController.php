<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Album;
use App\Models\Photo;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use ZipArchive;

class ClientController extends Controller
{
    public function access(Request $request): JsonResponse
    {
        $data = $request->validate([
            'share_token' => 'required|string',
            'access_code' => 'nullable|string',
        ]);

        $album = Album::where('share_token', $data['share_token'])->firstOrFail();

        if ($album->access_code && $album->access_code !== $data['access_code']) {
            return response()->json(['message' => 'Invalid access code.'], 403);
        }

        return response()->json([
            'album_id' => $album->id,
            'album_name' => $album->event_name,
            'client_name' => $album->client_name,
            'share_token' => $album->share_token,
        ]);
    }

    public function gallery(Request $request, string $token): JsonResponse
    {
        $album = Album::where('share_token', $token)->with('photos')->firstOrFail();

        $photos = $album->photos->map(function (Photo $photo) {
            return [
                'id'            => $photo->id,
                'album_id'      => $photo->album_id,
                'original_path' => $photo->original_path,
                'thumbnail_path'=> $photo->thumbnail_path,
                'original_url'  => Storage::disk('s3')->temporaryUrl($photo->original_path, now()->addHours(6)),
                'thumbnail_url' => Storage::disk('s3')->temporaryUrl($photo->thumbnail_path, now()->addHours(6)),
                'is_favorited'  => $photo->is_favorited,
            ];
        });

        return response()->json([
            'album' => [
                'id' => $album->id,
                'event_name' => $album->event_name,
                'client_name' => $album->client_name,
            ],
            'photos' => $photos,
        ]);
    }

    public function favorite(Request $request): JsonResponse
    {
        $data = $request->validate([
            'photo_id' => 'required|integer|exists:photos,id',
            'share_token' => 'required|string',
        ]);

        $album = Album::where('share_token', $data['share_token'])->firstOrFail();
        $photo = Photo::where('album_id', $album->id)->findOrFail($data['photo_id']);

        $photo->update(['is_favorited' => ! $photo->is_favorited]);

        return response()->json(['is_favorited' => $photo->fresh()->is_favorited]);
    }

    /**
     * Return a 6-hour signed download URL for a single photo.
     */
    public function downloadPhoto(Request $request, int $photoId): JsonResponse
    {
        $token = $request->query('token');
        $album = Album::where('share_token', $token)->firstOrFail();
        $photo = Photo::where('album_id', $album->id)->findOrFail($photoId);

        return response()->json([
            'download_url' => Storage::disk('s3')->temporaryUrl($photo->original_path, now()->addHours(6)),
        ]);
    }

    /**
     * Build a zip of the entire album and return a signed URL.
     * The zip is cached on S3 for 6 hours then expires.
     */
    public function downloadAlbum(string $token): JsonResponse
    {
        $album = Album::where('share_token', $token)->with('photos')->firstOrFail();

        $zipKey = "zips/{$album->id}/{$token}.zip";

        // Only rebuild the zip if it doesn't exist on S3 yet
        if (! Storage::disk('s3')->exists($zipKey)) {
            $tmpDir = storage_path('app/tmp');
            if (! is_dir($tmpDir)) {
                mkdir($tmpDir, 0755, true);
            }

            $localPath = "{$tmpDir}/client_{$album->id}_" . time() . '.zip';
            $zip = new \ZipArchive();
            $zip->open($localPath, \ZipArchive::CREATE);

            foreach ($album->photos as $photo) {
                $content = Storage::disk('s3')->get($photo->original_path);
                if ($content) {
                    $zip->addFromString(basename($photo->original_path), $content);
                }
            }

            $zip->close();

            Storage::disk('s3')->put($zipKey, file_get_contents($localPath));
            @unlink($localPath);
        }

        $safeEventName = preg_replace('/[^A-Za-z0-9_\-]/', '_', $album->event_name);

        return response()->json([
            'download_url' => Storage::disk('s3')->temporaryUrl($zipKey, now()->addHours(6)),
            'filename' => "{$safeEventName}.zip",
        ]);
    }
}
