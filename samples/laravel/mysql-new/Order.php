<?php

/**
 * Created by Reliese Model.
 */

namespace App\Models;

use Carbon\Carbon;
use Illuminate\Database\Eloquent\Model;

/**
 * Class Order
 * 
 * @property int $id
 * @property int $customer_id
 * @property float $total
 * @property string|null $note
 * @property Carbon $created_at
 * 
 * @property Customer $customer
 *
 * @package App\Models
 */
class Order extends Model
{
	protected $table = 'orders';
	public $timestamps = false;

	protected $casts = [
		'customer_id' => 'int',
		'total' => 'float'
	];

	protected $fillable = [
		'customer_id',
		'total',
		'note'
	];

	public function customer()
	{
		return $this->belongsTo(Customer::class);
	}
}
