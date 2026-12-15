namespace :arroyo do
  desc 'Limpia nombres de adjuntos con sufijo filename*= (previsualiza por defecto; APPLY=1 aplica)'
  task clean_attachment_filenames: :environment do
    apply = ENV['APPLY'] == '1'
    result = Arroyo::BackfillAttachmentFilenamesService.new(apply: apply).perform
    verb = apply ? 'Actualizados' : 'A actualizar'
    puts "#{verb}: #{result[:blobs]} blobs, #{result[:attachments]} adjuntos"
    puts 'Previsualización: ejecutar con APPLY=1 para aplicar.' unless apply
  end
end
