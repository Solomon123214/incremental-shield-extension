import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.5.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.170.0/testing/asserts.ts';

Clarinet.test({
  name: 'Verify observer registration and observation recording',
  async fn(chain: Chain, accounts: Map<string, Account>) {
    const deployer = accounts.get('deployer')!;
    const wallet1 = accounts.get('wallet_1')!;

    let block = chain.mineBlock([
      Tx.contractCall('observer-shield', 'register-observer', 
        [types.utf8('cosmic_explorer')], 
        wallet1.address
      ),
      Tx.contractCall('observer-shield', 'record-cosmic-observation', 
        [
          types.utf8('Andromeda Galaxy'),
          types.utf8('Galaxy'),
          types.utf8('00h 42m 44.3s'),
          types.utf8('+41° 16′ 09″'),
          types.utf8('Mauna Kea Observatory'),
          types.utf8('Excellent'),
          types.utf8('Clear Skies'),
          types.utf8('8-inch Schmidt-Cassegrain Telescope'),
          types.utf8('High resolution imaging of spiral structure'),
          types.none()
        ], 
        wallet1.address
      )
    ]);

    // Registration check
    block.receipts[0].result.expectOk().expectBool(true);

    // Observation recording check
    block.receipts[1].result.expectOk().expectUint(1);
  }
})