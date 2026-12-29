import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../channels/domain/channel.dart';
import 'pricing.dart';

/// Lote já validado: inteiros também em decimal, prontos para a aritmética.
typedef ValidBatch = ({
  Decimal pieces,
  Decimal printMinutes,
  List<({Decimal weight, Decimal costPerKg})> materials,
  Decimal totalWeight,
  Decimal averagePower,
  Decimal energyTariff,
  Decimal printerPrice,
  Decimal printerLifespanHours,
  Decimal maintenanceCostPerHour,
  Decimal laborMinutes,
  Decimal laborCostPerHour,
  Decimal failureRate,
  Decimal packagingPerPiece,
  Decimal extraCosts,
});

/// `rate` é a soma de comissão e imposto, em 0–100.
typedef ValidFees = ({Decimal rate, Decimal fixedFee, Decimal unitsPerOrder});

/// `percent` é o markup ou a margem, conforme o modo.
typedef ValidTerms = ({ValidFees fees, PriceMode mode, Decimal percent});

const _zero = '0';
const _hundred = '100';

/// Acumula os erros: cada leitura devolve o valor válido ou `null`, sem parar
/// na primeira falha.
final class Reader<F> {
  final issues = <PricingIssue<F>>[];

  Null reject(F field, IssueReason reason) {
    issues.add((field: field, reason: reason));
  }

  Decimal? decimal(F field, Decimal? value, {bool positive = false}) {
    if (value == null) return reject(field, IssueReason.missing);
    final sign = compareDecimals(value, Decimal(_zero));
    if (sign < 0) return reject(field, IssueReason.negative);
    if (positive && sign == 0) return reject(field, IssueReason.notPositive);
    return value;
  }

  Decimal? integer(F field, int? value, {bool positive = false}) {
    if (value == null) return reject(field, IssueReason.missing);
    if (value < 0) return reject(field, IssueReason.negative);
    if (positive && value == 0) return reject(field, IssueReason.notPositive);
    return Decimal('$value');
  }
}

PricingResult<ValidBatch, PricingField> validateBatch(BatchInput input) {
  final reader = Reader<PricingField>();

  final pieces = reader.integer(
    BatchField.pieces,
    input.pieces,
    positive: true,
  );
  final printMinutes = reader.integer(
    BatchField.printMinutes,
    input.printMinutes,
    positive: true,
  );

  if (input.materials.isEmpty) {
    reader.reject(BatchField.materials, IssueReason.missing);
  }
  final rows = [
    for (final (index, row) in input.materials.indexed)
      (
        weight: reader.decimal(MaterialWeight(index), row.weight),
        costPerKg: reader.decimal(MaterialCostPerKg(index), row.costPerKg),
      ),
  ];
  Decimal? totalWeight;
  if (rows.every((row) => row.weight != null)) {
    totalWeight = rows.fold<Decimal>(
      Decimal(_zero),
      (sum, row) => addDecimals(sum, row.weight!),
    );
    if (rows.isNotEmpty && compareDecimals(totalWeight, Decimal(_zero)) == 0) {
      reader.reject(BatchField.materials, IssueReason.notPositive);
    }
  }

  final averagePower = reader.decimal(
    BatchField.averagePower,
    input.averagePower,
    positive: true,
  );
  final energyTariff = reader.decimal(
    BatchField.energyTariff,
    input.energyTariff,
  );
  final printerPrice = reader.decimal(
    BatchField.printerPrice,
    input.printerPrice,
  );
  final printerLifespanHours = reader.decimal(
    BatchField.printerLifespanHours,
    input.printerLifespanHours,
    positive: true,
  );
  final maintenanceCostPerHour = reader.decimal(
    BatchField.maintenanceCostPerHour,
    input.maintenanceCostPerHour,
  );

  final times = [
    reader.integer(BatchField.preparationMinutes, input.preparationMinutes),
    reader.integer(BatchField.finishingMinutes, input.finishingMinutes),
    reader.integer(BatchField.assemblyMinutes, input.assemblyMinutes),
  ];
  final laborMinutes = times.contains(null)
      ? null
      : times.fold<Decimal>(
          Decimal(_zero),
          (sum, time) => addDecimals(sum, time!),
        );

  // Sem tempo de trabalho, o valor da hora pode ficar vazio; informado, é
  // sempre validado.
  Decimal? laborCostPerHour = Decimal(_zero);
  if (input.laborCostPerHour != null) {
    laborCostPerHour = reader.decimal(
      BatchField.laborCostPerHour,
      input.laborCostPerHour,
    );
  } else if (laborMinutes != null &&
      compareDecimals(laborMinutes, Decimal(_zero)) != 0) {
    laborCostPerHour = reader.reject(
      BatchField.laborCostPerHour,
      IssueReason.missing,
    );
  }

  final failureRate = reader.decimal(BatchField.failureRate, input.failureRate);
  if (failureRate != null &&
      compareDecimals(failureRate, Decimal(_hundred)) >= 0) {
    reader.reject(BatchField.failureRate, IssueReason.limitReached);
  }
  final packagingPerPiece = reader.decimal(
    BatchField.packagingPerPiece,
    input.packagingPerPiece,
  );
  final extraCosts = reader.decimal(BatchField.extraCosts, input.extraCosts);

  if (reader.issues.isNotEmpty) return PricingFailed(reader.issues);

  // Sem erro registrado, todas as leituras devolveram valor.
  return PricingOk((
    pieces: pieces!,
    printMinutes: printMinutes!,
    materials: [
      for (final row in rows) (weight: row.weight!, costPerKg: row.costPerKg!),
    ],
    totalWeight: totalWeight!,
    averagePower: averagePower!,
    energyTariff: energyTariff!,
    printerPrice: printerPrice!,
    printerLifespanHours: printerLifespanHours!,
    maintenanceCostPerHour: maintenanceCostPerHour!,
    laborMinutes: laborMinutes!,
    laborCostPerHour: laborCostPerHour!,
    failureRate: failureRate!,
    packagingPerPiece: packagingPerPiece!,
    extraCosts: extraCosts!,
  ));
}

/// `null` quando algum campo foi recusado; o erro já está no leitor.
ValidFees? _readFees(Reader<PricingField> reader, SaleFees input) {
  final commission = reader.decimal(TermsField.commission, input.commission);
  final tax = reader.decimal(TermsField.tax, input.tax);
  var rate = commission != null && tax != null
      ? addDecimals(commission, tax)
      : null;
  if (rate != null && compareDecimals(rate, Decimal(_hundred)) >= 0) {
    rate = reader.reject(TermsField.tax, IssueReason.limitReached);
  }

  final fixedFee = reader.decimal(TermsField.fixedFee, input.fixedFee);
  if (fixedFee != null &&
      compareDecimals(fixedFee, Decimal(_zero)) > 0 &&
      input.fixedFeeBasis == null) {
    reader.reject(TermsField.fixedFeeBasis, IssueReason.missing);
  }

  // Só a taxa por pedido é rateada; unidades vazias valem 1.
  final unitsPerOrder =
      input.fixedFeeBasis == FixedFeeBasis.perOrder &&
          input.unitsPerOrder != null
      ? reader.integer(
          TermsField.unitsPerOrder,
          input.unitsPerOrder,
          positive: true,
        )
      : Decimal('1');

  if (rate == null || fixedFee == null || unitsPerOrder == null) return null;
  return (rate: rate, fixedFee: fixedFee, unitsPerOrder: unitsPerOrder);
}

PricingResult<ValidTerms, PricingField> validateTerms(SaleTerms input) {
  final reader = Reader<PricingField>();
  final fees = _readFees(reader, input);
  final mode = input.priceMode;

  Decimal? percent;
  switch (mode) {
    case null:
      reader.reject(TermsField.priceMode, IssueReason.missing);
    case PriceMode.markup:
      percent = reader.decimal(TermsField.markup, input.markup);
    case PriceMode.margin:
      percent = reader.decimal(TermsField.margin, input.margin);
      // Comissão + imposto ≥ 100 já foi apontado em `tax`: `fees` é nulo e a
      // soma não roda.
      if (fees != null &&
          percent != null &&
          compareDecimals(addDecimals(fees.rate, percent), Decimal(_hundred)) >=
              0) {
        reader.reject(TermsField.margin, IssueReason.limitReached);
      }
  }

  if (reader.issues.isNotEmpty) return PricingFailed(reader.issues);
  return PricingOk((fees: fees!, mode: mode!, percent: percent!));
}

/// Devolve o preço já em centavos.
PricingResult<({Decimal price, ValidFees fees}), PricingField> validatePrice(
  Decimal? price,
  SaleFees input,
) {
  final reader = Reader<PricingField>();
  final value = reader.decimal(TermsField.price, price);
  final fees = _readFees(reader, input);

  if (reader.issues.isNotEmpty) return PricingFailed(reader.issues);
  return PricingOk((price: roundDecimal(value!, 2), fees: fees!));
}
