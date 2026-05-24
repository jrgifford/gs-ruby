# frozen_string_literal: true
module GS
  module Options
    PDFA                      = 'PDFA'
    BATCH                     = 'BATCH'
    SAFER                     = 'SAFER'
    NO_SAFER                  = 'NOSAFER'
    NO_PAUSE                  = 'NOPAUSE'
    DEVICE                    = 'DEVICE'
    PROCESS_COLOR_MODEL       = 'ProcessColorModel'
    PDFA_COMPATIBILITY_POLICY = 'PDFACompatibilityPolicy'
    OUTPUT_FILE               = 'OutputFile'
  end

  include Options
end
