// Exemple_BrokerCommand.cpp - usage des brokerCommand NOMMEES.
// L'include ci-dessous est ajoute automatiquement par Generate-ZorroSolution.ps1 pour tout script appelant
// brokerCommand (les noms CA_Bourse_* viennent de Includes\CA_BrokerCommands.h).
#include <zorro.h>
#include <CA_BrokerCommands.h>

DLLFUNC void run()
{
    if (is(INITRUN)) {
        // Par NOMS, plus par nombres bruts : choisir le compte des ordres, puis lire ses liquidites.
        brokerCommand(CA_Bourse_Comptes, (intptr_t)"PEA_CA");
        var cash = brokerCommand(CA_Bourse_Liquidites, (intptr_t)"PEA_CA");
        printf("\nLiquidites PEA : %.2f", (double)cash);
    }
    BarPeriod = 60;
}
