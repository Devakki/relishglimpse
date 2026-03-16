<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

class Album extends Model
{
    protected $fillable = [
        'photographer_id', 'client_name', 'event_name',
        'access_code', 'share_token', 'event_date',
    ];

    protected $casts = [
        'event_date' => 'datetime',
    ];

    protected static function boot(): void
    {
        parent::boot();
        static::creating(function ($album) {
            if (empty($album->share_token)) {
                $album->share_token = Str::uuid();
            }
        });
    }

    public function photographer(): BelongsTo
    {
        return $this->belongsTo(Photographer::class);
    }

    public function photos(): HasMany
    {
        return $this->hasMany(Photo::class);
    }
}
