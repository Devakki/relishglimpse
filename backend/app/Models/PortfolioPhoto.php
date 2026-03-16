<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PortfolioPhoto extends Model
{
    protected $fillable = [
        'photographer_id', 'category', 'photo_path', 'is_featured',
    ];

    protected $casts = [
        'is_featured' => 'boolean',
    ];

    public function photographer(): BelongsTo
    {
        return $this->belongsTo(Photographer::class);
    }
}
