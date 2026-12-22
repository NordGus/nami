class LedgersController < ApplicationController
  before_action :set_ledger, only: %i[ show edit update destroy ]

  # GET /ledgers or /ledgers.json
  def index
    @ledgers = Ledger.all
  end

  # GET /ledgers/1 or /ledgers/1.json
  def show
  end

  # GET /ledgers/new
  def new
    @ledger = Ledger.new
  end

  # GET /ledgers/1/edit
  def edit
  end

  # POST /ledgers or /ledgers.json
  def create
    @ledger = Ledger.new(ledger_params)

    respond_to do |format|
      if @ledger.save
        format.html { redirect_to @ledger, notice: "Ledger was successfully created." }
        format.json { render :show, status: :created, location: @ledger }
      else
        format.html { render :new, status: :unprocessable_content }
        format.json { render json: @ledger.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /ledgers/1 or /ledgers/1.json
  def update
    respond_to do |format|
      if @ledger.update(ledger_params)
        format.html { redirect_to @ledger, notice: "Ledger was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @ledger }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.json { render json: @ledger.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /ledgers/1 or /ledgers/1.json
  def destroy
    @ledger.destroy!

    respond_to do |format|
      format.html { redirect_to ledgers_path, notice: "Ledger was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_ledger
      @ledger = Ledger.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def ledger_params
      params.fetch(:ledger, {})
    end
end
