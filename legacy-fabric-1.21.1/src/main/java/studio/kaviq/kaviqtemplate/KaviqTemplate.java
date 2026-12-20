package studio.kaviq.kaviqtemplate;

import net.fabricmc.api.ModInitializer;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

public class KaviqTemplate implements ModInitializer {

    public static final String MOD_ID = KaviqTemplateCommon.MOD_ID;
    public static final Logger LOGGER =
            LoggerFactory.getLogger(MOD_ID);

    @Override
    public void onInitialize() {
        KaviqTemplateCommon.initialize("Fabric");
    }
}