import 'package:controla_fluxo_3d/features/auth/data/auth_datasource.dart';
import 'package:controla_fluxo_3d/features/auth/domain/account.dart';
import 'package:controla_fluxo_3d/features/auth/domain/auth_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

const ana = Account(id: 'u1', email: 'ana@example.test', name: 'Ana');
const anaSession = Account(id: 'u1', email: 'ana@example.test');

class MockAuthDatasource extends Mock implements AuthDatasource {}
