import argostranslate.package
import argostranslate.translate

argostranslate.package.update_package_index()

available_packages = argostranslate.package.get_available_packages()

package = next(
    p for p in available_packages
    if p.from_code == "en" and p.to_code == "he"
)

argostranslate.package.install_from_path(package.download())

print("Installed")
