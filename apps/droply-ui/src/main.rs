slint::include_modules!();

fn main() -> Result<(), slint::PlatformError> {
    let window = MainWindow::new()?;

    let weak_window = window.as_weak();
    window.on_choose_files(move || {
        if let Some(window) = weak_window.upgrade() {
            window.set_selected_files(
                "Selecao de arquivos sera conectada na fase de transferencia".into()
            );
            window.set_status_message("Interface de selecao preparada; transferencia ainda nao implementada".into());
        }
    });

    let weak_window = window.as_weak();
    window.on_open_settings(move || {
        if let Some(window) = weak_window.upgrade() {
            window.set_status_message("Configuracoes selecionadas".into());
        }
    });

    window.run()
}
