import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { ArrayMaxSize, IsArray, IsBoolean, IsIn, IsInt, IsNumber, IsOptional, IsString, IsUUID, Matches, MaxLength, Min, MinLength, ValidateNested } from 'class-validator';
import { PageQuery } from '../../../common/utils/pagination.js';

export class ConversionDto {
  @Matches(/^[a-z0-9_]{1,20}$/) unit: string;
  @IsNumber() @Min(0.000001) factor: number;
  @IsOptional() @IsInt() @Min(0) price?: number | null;
  @IsOptional() @IsString() @MaxLength(64) barcode?: string | null;
}

export class VariantDto {
  @ApiPropertyOptional({ description: "Bo'sh bo'lsa yangi variant" }) @IsOptional() @IsUUID() id?: string;
  @IsString() @MinLength(1) @MaxLength(120) name: string;
  @IsOptional() @IsString() @MaxLength(60) sku?: string;
  @IsOptional() @IsArray() @ArrayMaxSize(10) @IsString({ each: true }) barcodes?: string[];
  @IsInt() @Min(0) retailPrice: number;
  @ApiPropertyOptional({ description: "Mahsulot priceCurrency='USD' bo'lsa — narx dollarda; retailPrice server tomonidan kurs bo'yicha hisoblanadi" })
  @IsOptional() @IsNumber({ maxDecimalPlaces: 2 }) @Min(0) retailPriceUsd?: number | null;
  @IsOptional() @IsInt() @Min(0) wholesalePrice?: number | null;
  @IsOptional() @IsArray() @ValidateNested({ each: true }) @Type(() => ConversionDto) conversions?: ConversionDto[];
  @ApiPropertyOptional({ description: 'Joriy filial uchun kam qoldiq chegarasi (faqat omborda bor variant uchun)' }) @IsOptional() @IsNumber() @Min(0) minStock?: number | null;
  @ApiPropertyOptional({ description: 'Joriy filial uchun tannarx (faqat view_cost_price)' }) @IsOptional() @IsNumber() @Min(0) costPrice?: number | null;
}

export class ProductDto {
  @IsString() @MinLength(1) @MaxLength(200) name: string;
  @IsUUID() categoryId: string;
  @ApiPropertyOptional({ description: "Bo'sh bo'lsa avtomatik yasaladi" }) @IsOptional() @IsString() @MaxLength(60) sku?: string;
  @IsOptional() @IsArray() @ArrayMaxSize(10) @IsString({ each: true }) barcodes?: string[];
  @IsOptional() @IsString() @MaxLength(1000) description?: string | null;
  @Matches(/^[a-z0-9_]{1,20}$/) baseUnit: string;
  @IsBoolean() isDivisible: boolean;
  @IsArray() @ValidateNested({ each: true }) @Type(() => ConversionDto) conversions: ConversionDto[];
  @ApiPropertyOptional({ description: 'Variantsiz mahsulot narxi; 0 = sotilmaydi' }) @IsOptional() @IsInt() @Min(0) retailPrice?: number;
  @IsOptional() @IsInt() @Min(0) wholesalePrice?: number | null;
  @ApiPropertyOptional({ enum: ['UZS', 'USD'], description: "USD — narx dollarda saqlanadi, so'm narxi kurs o'zgarganda avtomatik qayta hisoblanadi" })
  @IsOptional() @IsIn(['UZS', 'USD']) priceCurrency?: 'UZS' | 'USD';
  @IsOptional() @IsNumber({ maxDecimalPlaces: 2 }) @Min(0) retailPriceUsd?: number | null;
  @IsBoolean() isVariable: boolean;
  @IsOptional() @IsArray() @ArrayMaxSize(200) @ValidateNested({ each: true }) @Type(() => VariantDto) variants?: VariantDto[];
  @ApiPropertyOptional({ description: "Variantsiz → variantli o'tishda mavjud qoldiq va tarix o'tadigan variant indeksi (standart 0)" })
  @IsOptional() @IsInt() @Min(0) baseStockToVariant?: number;
  @ApiPropertyOptional({ description: 'Joriy filial uchun kam qoldiq chegarasi (stock_levels)' }) @IsOptional() @IsNumber() @Min(0) minStock?: number | null;
  @ApiPropertyOptional({ description: 'Joriy filial uchun tannarx (faqat view_cost_price)' }) @IsOptional() @IsNumber() @Min(0) costPrice?: number | null;
  @IsOptional() @IsInt() version?: number;
}

export class ProductListQuery extends PageQuery {
  @IsOptional() @IsString() q?: string;
  @IsOptional() @IsUUID() categoryId?: string;
  @ApiPropertyOptional({ description: 'Faqat joriy filial omboridagilar' }) @IsOptional() @IsString() inBranch?: string;
  @IsOptional() @IsString() lowStock?: string;
}

export class MoveVariantHistoryDto {
  @IsUUID() toVariantId: string;
}

/** Filial bo'yicha narx (TZ 7.3): qator bo'lmasa umumiy narx ishlatiladi. */
export class BranchPriceDto {
  @IsOptional() @IsUUID() variantId?: string;
  @IsInt() @Min(1) retailPrice: number;
  @IsOptional() @IsInt() @Min(0) wholesalePrice?: number | null;
}
